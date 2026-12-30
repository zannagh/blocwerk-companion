import Foundation
@testable import Blocwerk

/// One training project's labels in the fake instance.
struct FakeLabels: Sendable {
    var stamp = 1
    var detection = "Done"
    var holds: [TrainingLabelHold] = []
    var areas: [TrainingLabelArea] = []
    var wholeImageChecked = false
    /// The holds somebody said are right.
    var vouched: Set<UUID> = []

    var draft: TrainingDraft {
        TrainingDraft(
            stamp: stamp, detection: detection, detectionError: detection == "Failed" ? "The detector failed." : nil,
            editable: detection == "Done" || detection == "Failed", canRetry: detection == "Failed",
            unchecked: holds.filter { $0.detected && !vouched.contains($0.id) }.map(\.id), wholeImageChecked: wholeImageChecked, holds: holds, areas: areas)
    }

    static func detected(_ count: Int) -> FakeLabels {
        FakeLabels(holds: (0..<count).map { index in
            var hold = TrainingLabelHold.added(x: 0.1 + Double(index) * 0.2, y: 0.5)
            hold.detected = true
            return hold
        })
    }
}
