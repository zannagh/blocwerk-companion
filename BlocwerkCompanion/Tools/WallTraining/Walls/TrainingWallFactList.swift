import Foundation

/// A heading and its points, in the instance's words.
struct TrainingWallFactList: Codable, Hashable, Sendable {
    let heading: String
    let items: [String]
}
