import Foundation
import Testing
@testable import Blocwerk

/// Ending a question, correcting an answer, and what an earlier answer is still good for.
@MainActor
struct PanelAnswerChangeTests {
    private typealias Support = PanelPhotoSupport
    private let source = PanelWallSource(document: Support.wall([(0, 0, "a"), (1, 0, "b")]))

    private func model(_ matcher: any PanelImageMatching = FixedPanelMatcher()) async -> PanelPhotosModel {
        let model = PanelPhotosModel(wallId: Support.wallId)
        model.matcher = matcher
        model.readyDelay = .zero
        model.matchLimit = .seconds(60)
        await model.load(source, reader: Support.reader)
        return model
    }

    private func clean() {
        PanelPhotoSupport.discardAll(partition: source.cacheIdentity)
    }

    /// Waits up to two seconds for `done`.
    private func until(_ done: () async -> Bool) async {
        for _ in 0..<200 {
            if await done() {
                return
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test(arguments: ["answered", "dropped", "closed"])
    func theComparisonStopsWhenTheQuestionEnds(_ ending: String) async {
        defer { clean() }
        let matcher = WaitingPanelMatcher()
        let model = await model(matcher)
        await model.add(Support.jpeg())
        let asking = Task { await model.askNext(source) }
        await until { await matcher.probe.isRunning && model.isReady }
        #expect(await matcher.probe.isRunning)
        switch ending {
        case "answered":
            model.choose(.centre)
            model.confirm()
        case "dropped":
            model.dropAsked()
        default:
            model.stopAsking()
        }
        await until { await matcher.probe.wasStopped }
        #expect(await matcher.probe.wasStopped)
        await asking.value
        #expect(model.guess == nil)
    }

    @Test func aDeletedPhotoAddedAgainIsComparedAfresh() async {
        defer { clean() }
        let model = await model()
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        model.changePanel(.centre)
        await model.askNext(source)
        #expect(model.guess?.reason == .earlier)
        model.dropAsked()
        await model.add(Support.jpeg())
        await model.askNext(source)
        #expect(model.guess == PanelGuess(cell: .centre, reason: .order))
    }

    @Test func deletingAllForgetsTheEarlierAnswers() async {
        defer { clean() }
        let model = await model()
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        model.changePanel(.centre)
        model.deleteAll(reader: PanelPhotoOwner(accountId: UUID(), keyTag: "b"))
        await model.add(Support.jpeg())
        await model.askNext(source)
        #expect(model.guess == PanelGuess(cell: .centre, reason: .order))
    }

    @Test func correctingTwoSwappedPanelsKeepsBothPhotos() async throws {
        defer { clean() }
        let model = await model()
        await model.add(Support.jpeg())
        await model.add(Support.jpeg(.green))
        await model.askNext(source)
        model.choose(Support.right)
        model.confirm()
        await model.askNext(source)
        model.choose(.centre)
        model.confirm()
        let onRight = try #require(model.draft.answer(for: Support.right)?.file)
        model.changePanel(.centre)
        await model.askNext(source)
        model.choose(Support.right)
        model.confirm()
        #expect(model.draft.waiting == [onRight] && model.draft.answers.map(\.cell) == [Support.right])
        let store = try #require(model.store)
        #expect(FileManager.default.fileExists(atPath: store.url(onRight).path(percentEncoded: false)))
        await model.askNext(source)
        #expect(model.asked == onRight && model.guess?.reason != .earlier)
    }
}
