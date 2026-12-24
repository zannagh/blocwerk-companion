import Foundation

/// What emptying a wall that only its first scan made would take back.
struct StartAgainOffer: Codable, Hashable, Sendable {
    /// The scan that made the wall: sent back, so another one is never undone.
    let scanId: UUID
    let panels: Int
    let holds: Int
    /// The angle from before the scan, which comes back; nil when it stays.
    let angle: Int?
    /// Why it is not possible now, in a sentence; nil when it is.
    let stopped: String?
}
