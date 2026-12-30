import Foundation

/// `GET …/projects/{id}/confirm-check`: what Confirm would say now.
struct TrainingCheck: Codable, Hashable, Sendable {
    let blocks: [String]
    let warnings: [String]
    let holds: Int
    let checkedHolds: Int
    let rejected: Int
    let canConfirm: Bool
    /// No answer settles it: the version does not fit into the owner's bytes. From contract 1.7.
    var noRoom: String? = nil

    /// "41 holds, 41 checked, 3 detections deleted.", as the web's confirm panel.
    var summary: String {
        "\(holds) holds, \(checkedHolds) checked, \(rejected) detections deleted."
    }
}
