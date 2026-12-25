import Foundation

/// What a queued write is called when several are counted: "1 log", "2 logs".
struct MarkKindWords: Equatable {
    let one: String
    let many: String

    init(_ kind: TrainingKind) {
        (one, many) = switch kind {
        case .hangboard: ("hangboard session", "hangboard sessions")
        case .pullups: ("pull-up session", "pull-up sessions")
        }
    }

    init(_ target: UploadTarget) {
        (one, many) = target.isVideo ? ("video", "videos") : ("photo", "photos")
    }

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
        case .logGrade: ("climb by grade", "climbs by grade")
        }
    }
}
