import Foundation

/// What a queued write is called when several are counted: "1 log", "2 logs".
struct MarkKindWords: Equatable {
    let one: String
    let many: String

    init(_ action: MarkAction) {
        (one, many) = switch action {
        case .logAttempt: ("log", "logs")
        case .setRating: ("rating", "ratings")
        case .setFavorite: ("favourite", "favourites")
        case .setProject: ("project", "projects")
        case .addComment: ("comment", "comments")
        case .deleteAttempt: ("deleted log", "deleted logs")
        case .deleteComment: ("deleted comment", "deleted comments")
        case .createBoulder: ("new boulder", "new boulders")
        case .reviseBoulder: ("boulder change", "boulder changes")
        }
    }
}
