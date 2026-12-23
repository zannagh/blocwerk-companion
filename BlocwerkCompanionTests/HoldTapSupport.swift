import Foundation
@testable import Blocwerk

enum HoldTapSupport {
    static func hold(
        _ x: Double, _ y: Double, radius: Double = 0.05, color: String? = nil, category: String = "Hand",
        kept: Bool = false, id: UUID = UUID(), on base: UUID? = nil, shape: [(Double, Double)]? = nil
    ) -> HoldsDocumentHold {
        HoldsDocumentHold(
            id: id, panelId: nil, generation: 0, x: x, y: y, radius: radius, color: color, category: category,
            handType: nil, onKickboard: false, isVirtual: false, kept: kept, stackedOn: base,
            shape: shape?.map { DocumentPoint(dx: $0.0, dy: $0.1) }, control: nil, holes: nil)
    }

    /// A square outline around the centre.
    static func square(_ half: Double) -> [(Double, Double)] {
        [(-half, -half), (half, -half), (half, half), (-half, half)]
    }
}
