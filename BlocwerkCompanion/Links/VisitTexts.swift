import Foundation

/// The web landing page's words for each state of a visitor link.
enum VisitTexts {
    static func title(_ answer: VisitLinkResponse) -> String {
        switch answer.state {
        case .open: "You're invited to visit \(answer.wallName ?? "a wall")"
        case .expired: "This invitation has expired"
        case .used: "This invitation was already used"
        case .signedIn: "This link is for guests"
        case .goToWall: "You're a member of this wall"
        case .invalid: "This invitation link doesn't work"
        }
    }

    static func body(_ answer: VisitLinkResponse) -> String {
        switch answer.state {
        case .open:
            "Look around the wall, its boulders and its 3D view as a guest until "
                + (answer.expiresAt.map(GalleryFormat.dateTime) ?? "the link ends")
                + ". You can look, but not log, rate or comment."
        case .expired: "Visitor links last 24 hours. Ask a member of the wall for a new one."
        case .used:
            "Visitor links work once, on the device that opened them first. Ask a member of the wall for a new one."
        case .signedIn:
            "You're signed in, and visitor links are for people without an account on the wall. Ask a member for the "
                + "wall's invite link to join it."
        case .goToWall: "Open the wall to look around."
        case .invalid: "Check that the whole link was copied, or ask a member of the wall for a new one."
        }
    }

    static let onceNote = "The link works once, on this device."
}
