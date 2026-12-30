import SwiftUI
import Testing
@testable import Blocwerk

/// A boulder that is looked at has its holds outlined and nothing more: no pull arrow and no squeeze axis, as on the
/// web. The overlay is the one of the photo, its full screen, its magnifier and the original's peek.
@MainActor
struct BoulderViewArrowsTests {
    private static let id = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!

    private static func hold(pull: DocumentPoint? = nil, squeeze: DocumentPoint? = nil) -> HoldsDocumentHold {
        HoldsDocumentHold(
            id: id, panelId: nil, generation: 1, x: 0.5, y: 0.5, radius: 0.08, color: nil, category: "Hand",
            handType: nil, onKickboard: false, isVirtual: false, kept: false, stackedOn: nil, shape: nil,
            control: nil, holes: nil, pull: pull, squeeze: squeeze)
    }

    @Test(arguments: [HoldKind.start, .normal, .top])
    func aBouldersHoldShowsNoArrowAndNoSqueezeAxis(kind: HoldKind) throws {
        let marked = Self.hold(pull: DocumentPoint(dx: 0, dy: 0.1), squeeze: DocumentPoint(dx: 0.1, dy: 0))
        // Both marks would have a place on this picture.
        let size = CGSize(width: 200, height: 200)
        #expect(HoldArrowGeometry.pull(of: marked, size: size) != nil)
        #expect(HoldArrowGeometry.squeeze(of: marked, size: size) != nil)
        let role = HoldRole(kind: kind, usage: .handAndFoot)
        let plain = try pixels([Self.hold()], role: role)
        #expect(try pixels([marked], role: role) == plain)
        // The hold itself is drawn.
        #expect(try pixels([], role: role) != plain)
    }

    private func pixels(_ holds: [HoldsDocumentHold], role: HoldRole) throws -> [UInt8] {
        let overlay = HoldOverlay(holds: holds, roles: [Self.id: role]).frame(width: 200, height: 200)
        let renderer = ImageRenderer(content: overlay)
        renderer.scale = 1
        let image = try #require(renderer.cgImage)
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(
                data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        return bytes
    }
}
