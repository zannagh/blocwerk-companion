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
    /// The reader's star on it; nil (absent) from an instance without stars, read as not starred.
    var isFavourite: Bool? = nil

    /// What the reader is in the team that runs the gym, in words; nil for a climber.
    var teamRole: String? {
        myRole.map { isOwner == true ? "maintainer" : $0.lowercased() }
    }

    var isStarred: Bool { isFavourite == true }

    /// The instance says whether it is starred: an older one leaves it out, and has no stars to offer.
    var hasStar: Bool { isFavourite != nil }

    /// Not one's own gym, and not one that is hidden already.
    var offersReport: Bool {
        isOwner != true && !isHidden
    }
}
