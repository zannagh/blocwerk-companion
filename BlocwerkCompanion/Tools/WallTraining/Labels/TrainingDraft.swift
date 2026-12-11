import Foundation

/// `GET …/projects/{id}/draft`: the labels as the editor opens them, with the stamp to save against.
struct TrainingDraft: Codable, Hashable, Sendable {
    let stamp: Int
    /// `Pending`, `Running`, `Done` or `Failed`.
    let detection: String
    let detectionError: String?
    let editable: Bool
    let canRetry: Bool
    /// The holds not checked yet, in reading order.
    let unchecked: [UUID]
    let wholeImageChecked: Bool
    let holds: [TrainingLabelHold]
    let areas: [TrainingLabelArea]

    var isDetecting: Bool {
        detection == "Pending" || detection == "Running"
    }

    var detectionFailed: Bool {
        detection == "Failed"
    }
}
