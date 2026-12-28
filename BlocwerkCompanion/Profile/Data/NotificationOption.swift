import Foundation

/// The push notification types a member can opt out of, by their wire names, with the web profile page's wording.
enum NotificationOption: String, CaseIterable, Identifiable, Sendable {
    case sessionStarted = "SessionStarted"
    case appOnline = "AppOnline"
    case boulderAdded = "BoulderAdded"
    case commentOnYourBoulder = "CommentOnYourBoulder"
    case sendOnYourBoulder = "SendOnYourBoulder"
    case betaOnYourBoulder = "BetaOnYourBoulder"
    case gradeVoteOnYourBoulder = "GradeVoteOnYourBoulder"
    case gradeDiscussion = "GradeDiscussion"
    case memberJoined = "MemberJoined"
    case wallModelReady = "WallModelReady"
    case wallUpdateReady = "WallUpdateReady"
    case contentReported = "ContentReported"
    case accessRequested = "AccessRequested"
    case gymRequests = "GymRequests"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sessionStarted: "Someone starts a session on your wall"
        case .appOnline: "App is back online after an update"
        case .boulderAdded: "A boulder is added to your wall"
        case .commentOnYourBoulder: "Someone comments on a boulder you set"
        case .sendOnYourBoulder: "Someone sends/flashes a boulder you set"
        case .betaOnYourBoulder: "Someone adds a beta video to a boulder you set"
        case .gradeVoteOnYourBoulder: "Someone votes for another grade on a boulder you set"
        case .gradeDiscussion: "Someone writes in a grade discussion you take part in"
        case .memberJoined: "Someone joins your wall"
        case .wallModelReady: "A wall's 3D model is ready, or ready to confirm"
        case .wallUpdateReady: "An update of a wall you administer is ready to review"
        case .contentReported:
            "Someone reports content on a wall you administer or in a gym you help run, "
                + "or a climber marks many boulders there as gone"
        case .accessRequested: "People ask to join a public wall you administer"
        case .gymRequests: "Your gym suggestion is answered"
        }
    }
}
