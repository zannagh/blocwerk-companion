import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// The heat map as a layer of the hold editor: what it is painted from, when it is known, and where it lies.
@MainActor
struct HoldHeatTests {
    private static let ids = HoldSuggestedSupport.ids

    private static func session() async -> HoldEditorSession {
        await HoldSuggestedSupport.session([
            HoldSuggestedSupport.hold(0), HoldSuggestedSupport.hold(1), HoldSuggestedSupport.hold(2, kind: .notFound),
        ])
    }

    /// A hold of another photo is the busiest.
    private static let uses = HoldUses(counts: [ids[0]: 3, ids[2]: 2, UUID(): 7], known: Set(ids))

    @Test func theUsedHoldsAgainstTheBusiestOfTheWall() async {
        let session = await Self.session()
        session.model.know(Self.uses)
        #expect(session.heat == nil)
        session.showHeat(true)
        #expect(session.heat == HoldHeat(points: [.init(x: 0.1, y: 0.05, radius: 0.02, count: 3)], max: 7))
        session.layers.notFound = true
        #expect(session.heat?.points.map(\.count) == [3, 2])
        session.showHeat(false)
        #expect(session.heat == nil)
    }

    @Test func switchedOnItAsksForBouldersThatAreNotKnown() async {
        let session = await Self.session()
        session.showHeat(true)
        #expect(session.heat == nil)
        #expect(session.usageRequests == 1)
        session.showHeat(false)
        #expect(session.usageRequests == 1)
        session.model.know(Self.uses)
        session.showHeat(true)
        #expect(session.heat != nil)
        #expect(HoldEditorSession(model: session.model, tools: nil, after: session).layers.heat)
    }

    @Test func aNewHoldAddsNothingAndAMovedOneTakesItsHeatAlong() async {
        let session = await Self.session()
        session.model.know(Self.uses)
        session.showHeat(true)
        session.model.add(x: 0.5, y: 0.5)
        #expect(session.heat?.points.count == 1)
        session.model.change(Self.ids[0]) { $0.x = 0.4 }
        #expect(session.heat?.points.map(\.x) == [0.4])
    }

    @Test func itIsPaintedInThePhotosShape() async throws {
        let heat = HoldHeat(points: [.init(x: 0.5, y: 0.5, radius: 0.05, count: 7)], max: 7)
        let image = try #require(await heat.painted(on: CGSize(width: 300, height: 600)))
        #expect(image.size == CGSize(width: 480, height: 960))
    }

    @Test func itLiesOnThePhotoWeakerWithoutAHighlight() async throws {
        let session = await Self.session()
        let stage = HoldStageView(session: session)
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        var state = HoldStageState(holds: session.model.holds, heat: photo)
        stage.show(photo, state)
        stage.layoutIfNeeded()
        let frame = try #require(stage.viewport?.frame)
        #expect(stage.heatView.image === photo && stage.heatView.frame == frame)
        #expect(abs(stage.heatView.alpha - 0.66) < 0.001)
        state.lit = [:]
        stage.show(photo, state)
        #expect(stage.heatView.alpha == 1)
        state.heat = nil
        stage.show(photo, state)
        #expect(stage.heatView.image == nil && stage.pickedHeat.image == nil)
    }
}
