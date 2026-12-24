import Foundation

/// The latest reset of a section that can still be undone.
struct SectionLastReset: Codable, Equatable, Sendable {
    /// Kept as it was sent: undoing names the reset by exactly this text.
    let at: String
    /// How many are in the archive because of it.
    let boulders: Int
}
