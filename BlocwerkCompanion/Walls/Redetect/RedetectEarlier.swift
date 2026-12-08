import Foundation

/// What a person said earlier at the spot of a new hold.
struct RedetectEarlier: Decodable, Equatable, Sendable {
    /// 0 not a hold, 1 set aside by an update, 2 deleted.
    let kind: Int
    let when: Date?
}
