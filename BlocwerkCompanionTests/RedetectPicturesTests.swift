import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What a re-detect card's two pictures show, as the web's `RedetectCard` builds them.
struct RedetectPicturesTests {
    private let hold = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!
    private let other = UUID(uuidString: "7A000000-0000-4000-8000-000000000002")!

    private var stored: [PanelHold] {
        [Self.panelHold(hold, x: 0.2, y: 0.3), Self.panelHold(other, x: 0.24, y: 0.3)]
    }

    private static func panelHold(_ id: UUID, x: Double, y: Double) -> PanelHold {
        PanelHold(
            id: id, x: x, y: y, radius: 0.02, shapePoints: nil, color: nil, hasProposedColor: false, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)
    }

    private func plan(_ kind: String, holdId: UUID?, others: [UUID] = [], detections: [Int] = [], aspect: Double? = 1) -> RedetectPlan {
        let proposal = RedetectProposal(
            key: "k", kind: kind, holdId: holdId, otherHoldIds: others, detections: detections, safe: false, doubt: "None", earlier: nil)
        let seen = (0..<2).map { RedetectDetection(index: $0, x: 0.2 + 0.1 * Double($0), y: 0.3, radius: 0.03, shapePoints: nil) }
        return RedetectPlan(proposals: [proposal], untraced: 0, detections: seen, photoAspect: aspect)
    }

    private func pictures(_ plan: RedetectPlan, holds: [PanelHold]? = nil) -> RedetectPictures? {
        RedetectPictures.of(plan.proposals[0], in: plan, holds: Dictionary(uniqueKeysWithValues: (holds ?? stored).map { ($0.id, $0) }))
    }

    @Test(arguments: ["BetterShape", "HandShape", "Split", "SomethingNew"])
    func aNewShapeShowsTheStoredHoldThenWhatWasSeen(kind: String) throws {
        let shown = try #require(pictures(plan(kind, holdId: hold, detections: [0, 1])))
        #expect(shown.now.map(\.role) == [.focus])
        #expect(shown.now.map(\.x) == [0.2])
        #expect(shown.then.map(\.role) == [.focus, .focus])
        #expect(shown.then.map(\.radius) == [0.03, 0.03])
    }

    @Test func aMergeDropsTheOtherHold() throws {
        let shown = try #require(pictures(plan("Merge", holdId: hold, others: [other])))
        #expect(shown.now.map(\.role) == [.focus, .going])
        #expect(shown.then.map(\.role) == [.focus])
        #expect(shown.then.map(\.x) == [0.2])
    }

    @Test func aStackKeepsBothAndMarksTheOneBelow() throws {
        let shown = try #require(pictures(plan("Stack", holdId: hold, others: [other])))
        #expect(shown.now.map(\.role) == [.focus, .focus])
        #expect(shown.then.map(\.role) == [.base, .focus])
        #expect(shown.then.map(\.x) == [0.24, 0.2])
    }

    @Test func aHoldNotFoundIsGoneThen() throws {
        let shown = try #require(pictures(plan("NotFound", holdId: hold)))
        #expect(shown.now.map(\.role) == [.focus])
        #expect(shown.then.isEmpty)
    }

    @Test func aNewHoldShowsBareWallNowAndTheHoldsOnIt() throws {
        let bare = try #require(pictures(plan("NewHold", holdId: nil, detections: [1])))
        #expect(bare.now.isEmpty)
        #expect(bare.then.map(\.role) == [.base])
        let large = try #require(pictures(plan("NewHold", holdId: nil, others: [other], detections: [1])))
        #expect(large.now.map(\.role) == [.onIt])
        #expect(large.then.map(\.role) == [.base, .onIt])
    }

    /// Both pictures show the same part, square on the photo, 1.9 times as wide as what is drawn in it.
    @Test func theFrameIsSquareOnTheWidePhoto() throws {
        let wide = try #require(pictures(plan("NotFound", holdId: hold, aspect: 2)))
        // A circle's radius counts along each side: 0.04 wide and 0.04 high, the height being 0.02 in photo widths.
        #expect(abs(wide.frame.width - 0.076) < 1e-9)
        #expect(abs(wide.frame.height - 0.152) < 1e-9)
        #expect(abs(wide.frame.midX - 0.2) < 1e-9)
        #expect(abs(wide.frame.midY - 0.3) < 1e-9)
    }

    @Test func aTinyHoldKeepsSomeWallAroundIt() throws {
        var tiny = stored[0]
        tiny = PanelHold(
            id: tiny.id, x: 0.5, y: 0.5, radius: 0.5,
            shapePoints: [.init(dx: 0, dy: 0), .init(dx: 0.002, dy: 0), .init(dx: 0, dy: 0.002)], color: nil,
            hasProposedColor: false, category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false,
            isVirtual: false)
        let shown = try #require(pictures(plan("NotFound", holdId: hold), holds: [tiny]))
        #expect(abs(shown.frame.width - 0.03) < 1e-9)
    }

    /// Half a picture would mislead: with anything missing the card says in words that it has none.
    @Test func whatCannotBeDrawnWholeHasNoPictures() {
        #expect(pictures(plan("BetterShape", holdId: hold, detections: [0]), holds: []) == nil)
        #expect(pictures(plan("Merge", holdId: hold, others: [UUID()])) == nil)
        #expect(pictures(plan("BetterShape", holdId: hold, detections: [7])) == nil)
        #expect(pictures(plan("BetterShape", holdId: hold)) == nil)
        #expect(pictures(plan("NewHold", holdId: nil)) == nil)
        #expect(pictures(plan("NotFound", holdId: hold, aspect: nil)) == nil)
        #expect(pictures(plan("NotFound", holdId: hold, aspect: 0)) == nil)
    }

    /// The plan is about the panel's photo of now: a photo of another shape is an earlier one.
    @Test func aPhotoOfAnotherShapeIsNotDrawnOn() {
        let plan = plan("NotFound", holdId: hold, aspect: 4.0 / 3)
        #expect(plan.fits(CGSize(width: 1920, height: 1440)))
        #expect(plan.fits(CGSize(width: 1920, height: 1441)))
        #expect(!plan.fits(CGSize(width: 1440, height: 1920)))
        #expect(!plan.fits(.zero))
    }

    /// The web's captions.
    @Test func anEmptyPictureSaysNothing() {
        #expect(RedetectText.nowCaption(isEmpty: false) == "On the wall now")
        #expect(RedetectText.nowCaption(isEmpty: true) == "On the wall now (nothing)")
        #expect(RedetectText.thenCaption(isEmpty: false) == "If you accept")
        #expect(RedetectText.thenCaption(isEmpty: true) == "If you accept (nothing)")
    }
}
