import Foundation

/// One part of the notice.
struct TrainingNoticeSection: Codable, Hashable, Sendable {
    let heading: String
    let text: String
}
