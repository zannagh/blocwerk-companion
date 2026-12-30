import Foundation

/// What a person reads once before adding photos. The words and their version come from the instance, which stores the
/// consent with that version.
struct TrainingNotice: Codable, Hashable, Sendable {
    let version: Int
    let title: String
    let sections: [TrainingNoticeSection]
}
