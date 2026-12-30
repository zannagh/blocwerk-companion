import Foundation

/// `POST …/training/photos`: what was made. Sent again after a lost answer, nothing is made twice.
struct TrainingWallMade: Codable, Hashable, Sendable {
    let made: [UUID]
    let alreadyThere: [UUID]
    let refused: [TrainingWallRefusal]

    var summary: String {
        switch made.count {
        case 0 where !alreadyThere.isEmpty: "These photos are there already"
        case 0: "No training photo was made"
        case 1: "1 training photo made"
        default: "\(made.count) training photos made"
        }
    }
}
