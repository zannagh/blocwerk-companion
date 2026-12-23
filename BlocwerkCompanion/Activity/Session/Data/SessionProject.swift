import Foundation

/// The boulder set as today's project on a live session.
struct SessionProject: Codable, Hashable, Sendable {
    let boulderId: UUID
    let wallId: UUID
    let name: String
    let grade: String?
    /// A circuit's grades for two and more laps; nil for any other boulder, and from an older server.
    var lapGrades: [String]? = nil
}
