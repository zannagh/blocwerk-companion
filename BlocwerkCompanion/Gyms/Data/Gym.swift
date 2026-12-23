import Foundation

/// A public gym, as `GET /api/v1/gyms` lists it.
struct Gym: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let address: String
    /// Hidden by the instance: only its maintainers see it, and it takes no climbs.
    var isHidden = false
    /// `Admin` or `Moderator`; nil for a climber.
    var myRole: String? = nil
    /// The reader has climbs from here that were imported from TopLogger; nil when the instance does not say.
    var syncedFromTopLogger: Bool? = nil
    /// The reader owns the gym; nil when the instance does not say.
    var isOwner: Bool? = nil

    /// Not one's own gym, and not one that is hidden already.
    var offersReport: Bool {
        isOwner != true && !isHidden
    }
}
