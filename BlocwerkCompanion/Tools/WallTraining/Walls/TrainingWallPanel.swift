import Foundation

/// One panel photo of the offer.
struct TrainingWallPanel: Codable, Hashable, Sendable {
    let panelId: UUID
    let col: Int
    let row: Int
    let holds: Int
    /// Those nobody vouched for on this photo.
    let toCheck: Int
    /// The training photo already made from it.
    var projectId: UUID? = nil

    var holdsText: String {
        if holds == 0 {
            return "no holds yet"
        }
        if toCheck == 0 {
            return holds == 1 ? "1 hold, checked" : "\(holds) holds, all checked"
        }
        return "\(toCheck) of \(holds) holds to check"
    }
}
