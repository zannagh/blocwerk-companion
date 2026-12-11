import Foundation

/// `GET …/projects/{id}/confirm-check`: what Confirm would say now.
struct TrainingCheck: Codable, Hashable, Sendable {
    let blocks: [String]
    let warnings: [String]
    let holds: Int
    let checkedHolds: Int
    let rejected: Int
    let canConfirm: Bool

    /// "41 holds, 41 checked, 3 detections deleted.", as the web's confirm panel.
    var summary: String {
        "\(holds) holds, \(checkedHolds) checked, \(rejected) detections deleted."
    }
}
