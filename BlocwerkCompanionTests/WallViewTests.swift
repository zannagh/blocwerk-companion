import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Blocwerk

@MainActor
struct WallViewTests {
    @Test func loadsTheWideWall() async throws {
        let model = WallViewModel(wallId: WallFixtureIDs.wide)
        await model.load(from: FixtureWallDataSource())
        #expect(model.state == .loaded)
        #expect(model.holdCount == 6)
        #expect(model.boulderCount == 4)
        #expect(model.list.active.first?.name == "Logging boulder 2")
        model.filter.search = "pinky"
        #expect(model.list.active.map(\.id) == [WallFixtureIDs.pinky])
    }

    @Test func gridStepsThroughThePanels() async throws {
        let data = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let grid = WallPanelGrid(wall: data.wall, holds: data.holds)
        let first = try #require(grid.first)
        #expect(first.col == 0 && first.row == 0)
        let right = try #require(grid.neighbour(of: first, dCol: 1, dRow: 0))
        #expect(right.col == 1)
        #expect(grid.neighbour(of: first, dCol: -1, dRow: 0) == nil)
        #expect(grid.holds(on: first).count == 3)
        let pinky = try #require(data.visibleBoulders.first { $0.id == WallFixtureIDs.pinky })
        let ids = Set(pinky.holds.map(\.holdId))
        #expect(grid.panels(of: ids).count == 2)
        #expect(grid.boulderHolds(on: right, holdIds: ids).count == 3)
    }

    @Test func unknownWallFails() async {
        let model = WallViewModel(wallId: UUID())
        await model.load(from: FixtureWallDataSource())
        if case .failed = model.state {
        } else {
            Issue.record("expected a failure")
        }
    }

    @Test func outlinesFollowTheWebOverlay() {
        let hold = HoldsDocumentHold(
            id: UUID(), panelId: nil, generation: 0, x: 0.5, y: 0.5, radius: 0.1, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: false, stackedOn: nil, shape: nil,
            control: nil, holes: nil)
        // Normalised per axis: a circle on a 2:1 photo is twice as wide as tall.
        let box = HoldOutline.path(for: hold, in: CGSize(width: 200, height: 100)).boundingRect
        #expect(abs(box.width - 40) < 0.01 && abs(box.height - 20) < 0.01)
        let square = [DocumentPoint(dx: 0, dy: 0), DocumentPoint(dx: 1, dy: 0), DocumentPoint(dx: 1, dy: 1)]
        #expect(HoldOutline.chaikin(square).count == 12)
    }

    @Test(arguments: [
        (HoldRole(kind: .start, usage: .footOnly), BoulderHoldColors.start),
        (HoldRole(kind: .top, usage: .handAndFoot), BoulderHoldColors.top),
        (HoldRole(kind: .normal, usage: .footOnly), BoulderHoldColors.foot),
        (HoldRole(kind: .normal, usage: .handOnly), BoulderHoldColors.normal),
    ])
    func boulderColoursByRole(role: HoldRole, colour: UInt32) {
        #expect(BoulderHoldColors.outline(role) == colour)
    }

    @Test func zoomKeepsThePhotoCovering() {
        let base = CGSize(width: 100, height: 50)
        let clamped = ZoomableArea<EmptyView>.clamped(
            CGSize(width: 500, height: -500), base: base, size: CGSize(width: 200, height: 100))
        #expect(clamped == CGSize(width: 50, height: -25))
    }
}
