import Foundation
import Testing
@testable import Blocwerk

/// "Sent" stays only as long as the update the photos were sent for does.
@MainActor
struct PanelPhotosSentTests {
    private typealias Support = PanelPhotoSupport
    private let source = PanelWallSource(document: Support.wall([(0, 0, "a"), (1, 0, "b")]))

    /// A model whose photo of the centre was sent.
    private func sent() async throws -> (model: PanelPhotosModel, runId: UUID) {
        let model = PanelPhotosModels.model(partition: source.cacheIdentity, wallId: Support.wallId)
        model.matcher = FixedPanelMatcher()
        model.readyDelay = .zero
        await model.load(source, reader: Support.reader)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        let stub = StubPanelUpdateService(cells: [.centre, Support.right])
        await model.send(source, reader: Support.reader) { _, store, _ in
            PanelUpdateSender(service: stub, store: store, pollDelay: .zero)
        }
        try #require(model.draft.sentAt != nil)
        return (model, try #require(model.draft.runId))
    }

    private func answers(_ id: UUID, _ status: Int, error: String? = nil, startedOver: Bool? = nil) -> StubPanelUpdateService {
        StubPanelUpdateService(
            cells: [], run: PanelUpdateRun(id: id, status: status, photos: [], videos: [], picks: [], error: error, fullRevision: startedOver))
    }

    private func clean() {
        PanelPhotosModels.signOut(Support.reader, of: source.cacheIdentity)
    }

    @Test func aFailedUpdateIsNoLongerSentAndSaysWhy() async throws {
        defer { clean() }
        let (model, runId) = try await sent()
        await model.followSent(answers(runId, PanelUpdateRun.failed, error: "The photo is too dark"))
        #expect(model.draft.sentAt == nil && model.draft.answers.count == 1)
        #expect(try #require(model.store).load()?.sentAt == nil)
        let text = try #require(model.updateFailure).text
        #expect(text.contains("The photo is too dark. The wall is unchanged."))
        #expect(text.hasSuffix("change them or send them again."))
        // Another send starts clean.
        let next = StubPanelUpdateService(cells: [.centre, Support.right])
        await model.send(source, reader: Support.reader) { _, store, _ in
            PanelUpdateSender(service: next, store: store, pollDelay: .zero)
        }
        #expect(model.updateFailure == nil && model.failure == nil && model.draft.sentAt != nil)
        #expect(await next.uploads.count == 1)
    }

    /// "Send" would send a usual update: the way back to the start over is named, and its card opens.
    @Test func aFailedStartOverIsSentAgainAsOne() async throws {
        defer { clean() }
        let (model, runId) = try await sent()
        await model.followSent(answers(runId, PanelUpdateRun.failed, error: "Too dark", startedOver: true))
        let failure = try #require(model.updateFailure)
        #expect(failure.startedOver && failure.text.contains("The wall was fully reset?"))
        #expect(!failure.text.contains("or send them again"))
    }

    @Test(arguments: [PanelUpdateRun.readyToApply, PanelUpdateRun.done])
    func anUpdateThatWorkedStaysSent(status: Int) async throws {
        defer { clean() }
        let (model, runId) = try await sent()
        await model.followSent(answers(runId, status))
        #expect(model.draft.sentAt != nil && model.updateFailure == nil)
    }

    @Test func aDiscardedUpdateIsNoLongerSentWithoutAFailure() async throws {
        defer { clean() }
        let (model, runId) = try await sent()
        await model.followSent(answers(runId, PanelUpdateRun.discarded))
        #expect(model.draft.sentAt == nil && model.updateFailure == nil)
    }
}
