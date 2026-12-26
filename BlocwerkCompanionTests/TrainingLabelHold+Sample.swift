import Foundation
@testable import Blocwerk

extension TrainingLabelHold {
    /// A plain circle as a person adds it.
    static func added(x: Double, y: Double) -> TrainingLabelHold {
        TrainingLabelHold(
            id: UUID(), x: x, y: y, radius: 0.02, shape: nil, color: nil, category: "Hand", material: nil, handType: nil,
            onKickboard: false, name: nil)
    }
}
