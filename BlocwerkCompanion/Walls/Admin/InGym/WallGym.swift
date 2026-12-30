import Foundation

/// The gym a wall is in, for whoever may take the wall out of it (`GET /api/v1/walls/{w}/gym`, contract 1.11.0).
struct WallGym: Codable, Equatable, Sendable {
    let gymId: UUID
    let gymName: String
    /// True for the wall's owner, who keeps the wall; false for an admin of the gym, who loses it.
    let isOwner: Bool

    /// What is asked before the wall is taken out. The words are the website's.
    var question: String {
        "It becomes a private home wall: its members and everything logged on it stay, visitors can't read it any more, and "
            + "the gym's admins and moderators lose their rights on it unless they are members. People with a share link can "
            + "still read it. "
            + (isOwner ? "It can't be put back into the gym." : "It stays with its owner and can't be put back into the gym.")
    }
}
