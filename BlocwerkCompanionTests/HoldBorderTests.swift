import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// The wall's border in the hold editor: on its own photo only, switched off under "Layers", and kept so.
@MainActor
struct HoldBorderTests {
    private let points = [DocumentPoint(dx: 0.1, dy: 0.2), DocumentPoint(dx: 0.9, dy: 0.2), DocumentPoint(dx: 0.5, dy: 0.8)]

    private func session() async -> HoldEditorSession {
        HoldEditorSession(model: await HoldBaseInstance().model(), tools: nil, store: UserDefaults(suiteName: UUID().uuidString)!)
    }

    @Test func theLineShowsOnItsPhotoOnly() async {
        let session = await session()
        session.know(WallBorder(panelId: session.model.panelId, points: points, canEdit: false))
        #expect(session.shownBorder == [CGPoint(x: 0.1, y: 0.2), CGPoint(x: 0.9, y: 0.2), CGPoint(x: 0.5, y: 0.8)])
        #expect(!session.mayEditBorder)
        session.know(WallBorder(panelId: UUID(), points: points, canEdit: true))
        #expect(session.borderLine.isEmpty && session.mayEditBorder)
        session.know(WallBorder(panelId: session.model.panelId, points: Array(points.prefix(2)), canEdit: true))
        #expect(session.borderLine.isEmpty)
    }

    @Test func theSwitchHidesTheLineAndIsKept() async {
        let store = UserDefaults(suiteName: UUID().uuidString)!
        #expect(HoldLayers(kept: store).border)
        var layers = HoldLayers(kept: store)
        layers.border = false
        layers.keep(in: store)
        #expect(!HoldLayers(kept: store).border)
        let session = await session()
        session.know(WallBorder(panelId: session.model.panelId, points: points, canEdit: true))
        session.layers.border = false
        #expect(session.shownBorder.isEmpty && !session.borderLine.isEmpty)
    }
}
