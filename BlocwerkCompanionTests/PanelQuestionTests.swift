import Foundation
import Testing
@testable import Blocwerk

/// The question itself: what is selected, and which taps count.
@MainActor
struct PanelQuestionTests {
    private typealias Support = PanelPhotoSupport
    private let source = PanelWallSource(document: Support.wall([(0, 0, "a"), (1, 0, "b")]))

    private func model(_ matcher: FixedPanelMatcher) async -> PanelPhotosModel {
        let model = PanelPhotosModel(wallId: Support.wallId)
        model.matcher = matcher
        model.readyDelay = .zero
        await model.load(source, reader: Support.reader)
        await model.add(Support.jpeg())
        return model
    }

    private func clean() {
        PanelPhotoSupport.discardAll(partition: source.cacheIdentity)
    }

    @Test func nothingIsSelectedUntilThePicturesWereCompared() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher(found: [.centre: 0.9, Support.right: 0.2]))
        var atFirst: PanelCell?
        await model.askNext(source) { atFirst = model.selected }
        #expect(atFirst == nil && model.selected == Support.right)
    }

    @Test func aTappedPanelStaysWhateverThePicturesSay() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher(found: [.centre: 0.9, Support.right: 0.2]))
        await model.askNext(source) { model.choose(.centre) }
        #expect(model.selected == .centre && model.guess?.cell == Support.right)
    }

    @Test func aSlowComparisonFallsBackToTheOrder() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher(found: [.centre: 0.9, Support.right: 0.2], delay: .seconds(30)))
        model.matchLimit = .milliseconds(20)
        await model.askNext(source)
        #expect(model.guess == PanelGuess(cell: .centre, reason: .order) && model.selected == .centre)
    }

    @Test func aFailedComparisonIsLabelledAsTheOrderAndNeverAsAMatch() async {
        defer { clean() }
        let matcher = FixedPanelMatcher(found: [.centre: 0.9, Support.right: 0.2], error: .unreadable)
        let model = await model(matcher)
        await model.askNext(source)
        #expect(model.guess?.reason == .order && model.guess?.reason.label == "Next in order")
    }

    @Test func anUnclearComparisonIsLabelledAsTheOrderToo() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher(found: [.centre: 0.50, Support.right: 0.48]))
        await model.askNext(source)
        #expect(model.guess == PanelGuess(cell: .centre, reason: .order))
    }

    @Test func aTapMeantForTheLastQuestionDoesNothing() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher())
        await model.askNext(source) {
            model.choose(.centre)
            model.confirm()
            model.dropAsked()
        }
        #expect(model.draft.waiting.count == 1 && model.draft.answers.isEmpty && model.isReady)
        model.confirm()
        #expect(model.draft.answers.map(\.cell) == [.centre])
    }

    @Test func theSecondPhotoOfATwoPanelWallIsComparedToo() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher(found: [.centre: 0.1, Support.right: 0.9]))
        await model.askNext(source)
        model.confirm()
        await model.add(Support.jpeg(.green))
        await model.askNext(source)
        #expect(model.guess == PanelGuess(cell: .centre, reason: .repeated) && model.selected == nil)
        model.confirm()
        #expect(model.draft.waiting.count == 1 && model.draft.answers.count == 1)
    }

    @Test func aClosedQuestionGetsNoLateSuggestion() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher(found: [.centre: 0.9, Support.right: 0.2]))
        await model.askNext(source) { model.stopAsking() }
        #expect(model.asked == nil && model.guess == nil && model.selected == nil)
    }

    @Test func theQuestionClosesWhenSomebodyElseSignsIn() async {
        defer { clean() }
        let model = await model(FixedPanelMatcher())
        await model.askNext(source)
        await model.load(source, reader: PanelPhotoOwner(accountId: UUID(), keyTag: "b"))
        #expect(model.asked == nil && model.draft.isEmpty && model.access == .someoneElses)
    }
}
