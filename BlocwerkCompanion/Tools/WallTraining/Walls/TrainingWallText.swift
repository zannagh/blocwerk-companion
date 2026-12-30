import Foundation

/// What a wall's owner agrees to, and its version, which goes back with the agreement.
struct TrainingWallText: Codable, Hashable, Sendable {
    let version: Int
    let paragraphs: [String]
}
