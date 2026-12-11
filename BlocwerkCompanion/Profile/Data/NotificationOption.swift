import Foundation

/// The push notification types a member can opt out of, by their wire names, with the web profile page's wording.
enum NotificationOption: String, CaseIterable, Identifiable, Sendable {
    case sessionStarted = "SessionStarted"
    case appOnline = "AppOnline"
    case boulderAdded = "BoulderAdded"
    case commentOnYourBoulder = "CommentOnYourBoulder"
    case sendOnYourBoulder = "SendOnYourBoulder"
    case betaOnYourBoulder = "BetaOnYourBoulder"
    case memberJoined = "MemberJoined"
    case wallModelReady = "WallModelReady"
    case wallUpdateReady = "WallUpdateReady"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sessionStarted: "Someone starts a session on your wall"
        case .appOnline: "App is back online after an update"
        case .boulderAdded: "A boulder is added to your wall"
        case .commentOnYourBoulder: "Someone comments on a boulder you set"
        case .sendOnYourBoulder: "Someone sends/flashes a boulder you set"
        case .betaOnYourBoulder: "Someone adds a beta video to a boulder you set"
        case .memberJoined: "Someone joins your wall"
        case .wallModelReady: "A 3D wall model you started is ready"
        case .wallUpdateReady: "An update of a wall you administer is ready to review"
        }
    }
}
