import Foundation

/// The body of "Right" and of taking it back.
struct TrainingRightRequest: Codable, Hashable, Sendable {
    let stamp: Int
    let right: Bool
}
