import Foundation
import Testing
@testable import Blocwerk

/// What may happen while photos are sent, and what is left afterwards.
@MainActor
struct PanelPhotosSendTests {
    private typealias Support = PanelPhotoSupport
    private let source = PanelWallSource(document: Support.wall([(0, 0, "a"), (1, 0, "b")]))
    private let stub = StubPanelUpdateService(cells: [.centre, Support.right])

    /// A model with an answered photo of the centre.
    private func prepared() async -> PanelPhotosModel {
        let model = PanelPhotosModels.model(partition: source.cacheIdentity, wallId: Support.wallId)
        model.matcher = FixedPanelMatcher()
        model.readyDelay = .zero
        await model.load(source, reader: Support.reader)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        return model
    }

    private func send(_ model: PanelPhotosModel, _ service: any PanelUpdateService) async {
        await model.send(source, reader: Support.reader) { _, store, _ in
            PanelUpdateSender(service: service, store: store, pollDelay: .zero)
        }
    }

    private func clean() {
        PanelPhotosModels.signOut(Support.reader, of: source.cacheIdentity)
    }

    @Test func sentPhotosStayAndCanBeSentAgain() async throws {
        defer { clean() }
        let model = await prepared()
        await send(model, stub)
        let file = try #require(model.draft.answers.first?.file)
        #expect(model.failure == nil && model.draft.sentAt != nil)
        #expect(try #require(model.store).load() == model.draft)
        #expect(FileManager.default.fileExists(atPath: try #require(model.store).url(file).path(percentEncoded: false)))
        // The instance threw the update away: a new run gets the same photo.
        let next = StubPanelUpdateService(cells: [.centre, Support.right])
        await send(model, next)
        #expect(model.failure == nil)
        #expect(await next.uploads == [file])
    }

    @Test func sentPhotosGoOnlyWhenTheReaderDeletesThem() async throws {
        defer { clean() }
        let model = await prepared()
        await send(model, stub)
        model.deleteAll(reader: Support.reader)
        #expect(model.draft.isEmpty && model.draft.sentAt == nil)
        #expect(try #require(model.store).load() == nil)
    }

    @Test func aPageOpenedAgainWhileSendingSharesTheSendAndCannotEdit() async {
        defer { clean() }
        let model = await prepared()
        let gate = GatedPanelService(inner: stub)
        let sending = Task { await send(model, gate) }
        await gate.reached()
        let again = PanelPhotosModels.model(partition: source.cacheIdentity, wallId: Support.wallId)
        await again.load(source, reader: Support.reader)
        #expect(again === model && again.isSending)
        again.removePhoto(.centre)
        again.deleteAll(reader: Support.reader)
        await send(again, stub)
        #expect(again.draft.answers.count == 1)
        #expect(await stub.uploads.isEmpty)
        await gate.open()
        await sending.value
        #expect(await stub.uploads.count == 1)
        #expect(!model.isSending && model.draft.sentAt != nil)
    }

    @Test func anAnswerTheWallHasOvertakenIsNotSent() async {
        defer { clean() }
        let model = await prepared()
        let changed = PanelWallSource(document: Support.wall([(0, 0, "z"), (1, 0, "b")]))
        await model.send(changed, reader: Support.reader) { _, store, _ in
            PanelUpdateSender(service: stub, store: store, pollDelay: .zero)
        }
        #expect(model.failure == "Centre panel: the wall changed since you answered. Check this panel again.")
        #expect(await stub.uploads.isEmpty && model.draft.sentAt == nil)
    }

    @Test func startingOverNeedsAPhotoOfEveryPanel() async {
        defer { clean() }
        let model = await prepared()
        await model.send(source, reader: Support.reader, startingOver: true) { _, store, _ in
            PanelUpdateSender(service: stub, store: store, pollDelay: .zero)
        }
        #expect(model.failure == "Starting over needs a new photo of every panel. Still without one: Right panel.")
        #expect(await stub.uploads.isEmpty && model.draft.sentAt == nil)
        await model.add(Support.jpeg(.green))
        await model.askNext(source)
        model.choose(Support.right)
        model.confirm()
        await model.send(source, reader: Support.reader, startingOver: true) { _, store, _ in
            PanelUpdateSender(service: stub, store: store, pollDelay: .zero)
        }
        #expect(model.failure == nil)
        #expect(await stub.started?.fullRevision == true)
    }

    @Test func aStartOverThatFailedIsRepeatedAsOne() async throws {
        defer { clean() }
        let model = await prepared()
        await model.add(Support.jpeg(.green))
        await model.askNext(source)
        model.choose(Support.right)
        model.confirm()
        // The instance still compares the photos when the first send gives up.
        let slow = StubPanelUpdateService(cells: [.centre, Support.right], sortsInstantly: false)
        let send = {
            await model.send(source, reader: Support.reader, startingOver: true) { _, store, _ in
                PanelUpdateSender(service: slow, store: store, pollDelay: .zero, polls: 2)
            }
        }
        await send()
        #expect(model.failure == PanelUpdateError.stillSorting.errorDescription && model.draft.sentAt == nil)
        #expect(await slow.started == nil)
        await slow.finishSorting()
        await send()
        #expect(model.failure == nil && model.draft.sentAt != nil)
        #expect(await slow.started?.fullRevision == true)
        #expect(await slow.uploads.count == 2)
    }

    @Test func aPhotoAddedWhileSendingIsKept() async throws {
        defer { clean() }
        let model = await prepared()
        let gate = GatedPanelService(inner: stub)
        let sending = Task { await send(model, gate) }
        await gate.reached()
        await model.add(Support.jpeg(.green))
        await gate.open()
        await sending.value
        let added = try #require(model.draft.waiting.first)
        let store = try #require(model.store)
        #expect(FileManager.default.fileExists(atPath: store.url(added).path(percentEncoded: false)))
        #expect(store.load()?.waiting == [added] && model.draft.answers.count == 1)
    }

    @Test func signingOutStopsARunningSendAndLeavesNothing() async {
        let model = await prepared()
        let gate = GatedPanelService(inner: stub)
        let sending = Task { await send(model, gate) }
        await gate.reached()
        clean()
        await gate.open()
        await sending.value
        #expect(await stub.uploads.isEmpty)
        #expect(PanelPhotoStore.drafts(partition: source.cacheIdentity).isEmpty)
    }

    @Test func anotherReaderDoesNotSeeARunningSend() async {
        defer { clean() }
        let model = await prepared()
        let gate = GatedPanelService(inner: stub)
        let sending = Task { await send(model, gate) }
        await gate.reached()
        await model.load(source, reader: PanelPhotoOwner(accountId: UUID(), keyTag: "b"))
        #expect(model.access == .someoneElses)
        await gate.open()
        await sending.value
    }
}
