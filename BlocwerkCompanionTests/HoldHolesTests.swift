import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// Pocket holes of an outline: read, drawn open, never sent, and gone with any edit of the outline.
@MainActor
struct HoldHolesTests {
    private static let id = UUID(uuidString: "7A000000-0000-4000-8000-0000000000B1")!

    private static func square(_ half: Double) -> [DocumentPoint] {
        let corners: [(Double, Double)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        return corners.map { DocumentPoint(dx: $0.0 * half, dy: $0.1 * half) }
    }

    private static func hold(revision: Int? = 0) -> PanelHold {
        PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.2, shapePoints: square(0.2), color: "blue", hasProposedColor: false,
            category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false,
            revision: revision, shapeHoles: [square(0.05)])
    }

    private func session() async -> HoldEditorSession {
        let holds = [Self.hold()]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in holds },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return HoldEditorSession(model: model, tools: nil)
    }

    private func decoded(_ holes: String) throws -> PanelHold {
        let json = """
        { "id": "\(Self.id)", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": [{"dx": -0.1, "dy": -0.1},
          {"dx": 0.1, "dy": -0.1}, {"dx": 0, "dy": 0.1}], "color": null, "hasProposedColor": false, "category": "Hand",
          "material": null, "handType": null, "isOnKickboard": false, "needsReview": false, "isVirtual": false\(holes) }
        """
        return try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8))
    }

    @Test func aHoldDecodesWithAndWithoutHoles() throws {
        let without = try decoded("")
        #expect(without.shapeHoles == nil && EditedHold(without).outline.holes == nil)
        let ring = #"[{"dx": 0, "dy": 0}, {"dx": 0.01, "dy": 0}, {"dx": 0, "dy": 0.01}]"#
        let read = EditedHold(try decoded(#", "shapeHoles": [\#(ring), [{"dx": 0, "dy": 0}]]"#))
        #expect(read.outline.holes?.map(\.count) == [3])
        // Without an outline there is nothing to have holes in.
        #expect(HoldShape(read: nil, control: nil, holes: [Self.square(0.01)]).holes == nil)
    }

    @Test func aReshapeDropsTheHolesAndUndoBringsThemBack() async {
        let session = await session()
        session.choose(.shape)
        session.model.selectedId = Self.id
        #expect(session.model.holds[0].outline.holes?.count == 1)
        session.toggleSmooth()
        #expect(session.model.holds[0].outline.isSmooth && session.model.holds[0].outline.holes == nil)
        session.undo()
        #expect(session.model.holds[0].outline.holes?.count == 1)
    }

    @Test(arguments: [0, nil] as [Int?])
    func anUntouchedOrMovedHoldSendsNoOutline(revision: Int?) {
        let read = EditedHold(Self.hold(revision: revision))
        #expect(read == EditedHold(Self.hold(revision: revision)))
        #expect(read.update(from: read).outline == nil)
        var moved = read
        moved.x = 0.6
        #expect(moved.update(from: read).outline == nil)
        #expect(moved.outline.holes?.count == 1)
    }

    @Test func aTapInAHoleStillMeansTheHold() {
        let viewport = StageViewport(photo: CGSize(width: 1000, height: 1000), view: CGSize(width: 400, height: 400))
        let holds = [EditedHold(Self.hold())]
        #expect(HoldHitTest.hold(at: CGPoint(x: 200, y: 200), in: holds, viewport: viewport)?.id == Self.id)
    }

    /// How opaque the holds' layer is at these points. The outline spans 120 to 280 points, the hole 180 to 220.
    private func alpha(lit: HighlightLook?, at points: [CGPoint]) -> [Double] {
        let size = CGSize(width: 400, height: 400)
        let view = HoldLayerView(frame: CGRect(origin: .zero, size: size))
        var state = HoldStageState(holds: [EditedHold(Self.hold())])
        state.lit = lit.map { [Self.id: $0] }
        view.show(state, viewport: StageViewport(photo: CGSize(width: 1000, height: 1000), view: size))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in view.draw(view.bounds) }
        return points.map { point in
            guard let pixel = image.cgImage?.cropping(to: CGRect(x: point.x, y: point.y, width: 1, height: 1)) else {
                return -1
            }
            var bytes = [UInt8](repeating: 0, count: 4)
            let context = CGContext(
                data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return Double(bytes[3]) / 255
        }
    }

    @Test func theFillLeavesTheHoleOpen() {
        let drawn = alpha(lit: nil, at: [CGPoint(x: 200, y: 200), CGPoint(x: 150, y: 200)])
        #expect(drawn[0] == 0)
        #expect(drawn[1] > 0.1)
    }

    @Test func underAHighlightTheHoleStaysDark() {
        let look = HighlightLook(color: .white, dash: [], sign: nil)
        let drawn = alpha(lit: look, at: [CGPoint(x: 200, y: 200), CGPoint(x: 150, y: 200)])
        #expect(drawn[0] > 0.5)
        #expect(drawn[1] == 0)
    }
}
