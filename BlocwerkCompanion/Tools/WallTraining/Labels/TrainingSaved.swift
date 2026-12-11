import Foundation

/// A saved draft or areas: the stamp for the next save.
struct TrainingSaved: Codable, Hashable, Sendable {
    let stamp: Int
}
