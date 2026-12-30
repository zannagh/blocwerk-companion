import Foundation

/// What the owner is shown beside the switch, as the website words it (app contract 1.18).
struct TrainingWallFacts: Codable, Hashable, Sendable {
    let used: TrainingWallFactList
    let notUsed: TrainingWallFactList
    let note: String
}
