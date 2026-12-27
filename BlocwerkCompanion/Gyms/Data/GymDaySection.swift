import Foundation

/// A section as it hung on a day.
struct GymDaySection: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let boulders: [GymDayBoulder]
}
