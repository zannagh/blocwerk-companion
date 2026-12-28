import Foundation

/// What is reported (`kind` of `POST /api/v1/reports`).
enum ReportKind: String, Sendable {
    case comment = "Comment"
    case betaVideo = "BetaVideo"
    case galleryImage = "GalleryImage"
    case boulder = "Boulder"
    case person = "Person"
    case gym = "Gym"
    /// A message of a grade discussion; hidden and removed like a comment.
    case disputeMessage = "DisputeMessage"
    /// A request to join a public wall, reported by one of its admins.
    case accessRequest = "AccessRequest"

    /// A reported comment, clip or photo is hidden from the reader; a boulder stays on the wall, a person until blocked,
    /// a gym stays listed. A request to join leaves only the list of the admin who reported it (`JoinRequestsModel.hide`).
    var hidesWhenReported: Bool {
        switch self {
        case .comment, .betaVideo, .galleryImage, .disputeMessage: true
        case .boulder, .person, .gym, .accessRequest: false
        }
    }

    /// How the sheet names it: "Report this comment".
    var noun: String {
        switch self {
        case .comment: "comment"
        case .betaVideo: "beta video"
        case .galleryImage: "photo"
        case .boulder: "boulder"
        case .person: "person"
        case .gym: "gym"
        case .accessRequest: "request"
        case .disputeMessage: "message"
        }
    }
}
