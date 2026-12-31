import Foundation

/// The scans that wait for their computation, kept for the case that the app ends.
struct HoldScanLine: Codable, Equatable, Sendable {
    var waiting: [UUID] = []
    /// Being computed with the app in front. Not taken up again by itself: if the computation ended the app, it would
    /// do so at every start.
    var running: UUID?
}
