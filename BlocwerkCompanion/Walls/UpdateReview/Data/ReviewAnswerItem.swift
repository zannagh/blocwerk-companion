import Foundation

/// One answer sent to the review: the item's key and the answer (`undo` takes one back).
struct ReviewAnswerItem: Codable, Equatable, Sendable {
    let key: String
    let answer: ReviewAnswer
}
