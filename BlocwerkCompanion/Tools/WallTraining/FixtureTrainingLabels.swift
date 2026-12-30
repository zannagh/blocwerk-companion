import Foundation
import Synchronization

/// The sample project's labels, kept in memory for the run: four holds, two of them not checked.
final class FixtureTrainingLabels: Sendable {
    private struct State {
        var stamp = 1
        var holds = FixtureTrainingLabels.sample
        var unchecked = Array(FixtureTrainingLabels.sample.prefix(2).map(\.id))
        var areas: [TrainingLabelArea] = []
        var wholeImageChecked = false
        var hasReadNotice = false
    }

    static let shared = FixtureTrainingLabels()

    private let state = Mutex(State())

    var hasReadNotice: Bool {
        state.withLock { $0.hasReadNotice }
    }

    func readNotice() {
        state.withLock { $0.hasReadNotice = true }
    }

    private static var detection: String {
        #if DEBUG
        DebugLaunch.recognition?.detection ?? "Done"
        #else
        "Done"
        #endif
    }

    var draft: TrainingDraft {
        let detection = Self.detection
        return state.withLock {
            TrainingDraft(
                stamp: $0.stamp, detection: detection, detectionError: nil, editable: true,
                canRetry: detection == "Failed", unchecked: $0.unchecked,
                wholeImageChecked: $0.wholeImageChecked, holds: $0.holds, areas: $0.areas)
        }
    }

    /// As the instance: a changed hold counts as checked.
    func save(_ change: TrainingDraftSave) throws -> TrainingSaved {
        try advance(change.stamp) { state in
            let updated = Dictionary(change.updated.map { ($0.id, $0) }) { first, _ in first }
            let deleted = Set(change.deleted)
            state.holds = state.holds.filter { !deleted.contains($0.id) }.map { updated[$0.id] ?? $0 } + change.added
            state.unchecked.removeAll { deleted.contains($0) || updated[$0] != nil }
        }
    }

    func save(_ change: TrainingAreasSave) throws -> TrainingSaved {
        try advance(change.stamp) { state in
            state.areas = change.areas
            state.wholeImageChecked = change.wholeImageChecked
        }
    }

    private func advance(_ stamp: Int, _ edit: (inout State) -> Void) throws -> TrainingSaved {
        try state.withLock {
            guard $0.stamp == stamp else {
                throw APIError.rejected(message: TrainingText.savedMeanwhile)
            }
            edit(&$0)
            $0.stamp += 1
            return TrainingSaved(stamp: $0.stamp)
        }
    }

    private static let sample: [TrainingLabelHold] = [
        hold("1", x: 0.3, y: 0.3, color: "red"),
        hold("2", x: 0.7, y: 0.35, color: "blue", shape: [(-0.07, -0.04), (0.06, -0.05), (0.08, 0.03), (-0.02, 0.06)]),
        hold("3", x: 0.35, y: 0.65, color: "green", name: "Big jug", material: "PU"),
        hold("4", x: 0.72, y: 0.72, color: nil),
    ]

    private static func hold(
        _ number: String, x: Double, y: Double, color: String?, name: String? = nil, material: String? = nil,
        shape: [(Double, Double)]? = nil
    ) -> TrainingLabelHold {
        TrainingLabelHold(
            id: UUID(uuidString: "0c1f3a52-6f0e-4b0a-9a51-00000000000\(number)") ?? UUID(), x: x, y: y, radius: 0.07,
            shape: shape?.map { DocumentPoint(dx: $0.0, dy: $0.1) }, color: color, category: "Hand", material: material,
            handType: nil, onKickboard: false, name: name, detected: true)
    }
}
