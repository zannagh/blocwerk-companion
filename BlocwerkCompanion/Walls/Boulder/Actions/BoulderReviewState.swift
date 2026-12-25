import Foundation

/// What the boulder page says about a boulder the last wall update left for review, as the web's notice: a hold moved
/// or was lost, or it is only marked. Nobody is offered to sign it off without learning that a hold moved.
enum BoulderReviewState: Equatable {
    /// Marked, and no hold of it moved; `mayConfirm` only when the instance said so.
    case marked(mayConfirm: Bool)
    /// This many of its holds moved or were not found again; `mayArchive` only when the instance said so.
    case moved(Int, mayArchive: Bool)

    /// Nil when there is nothing to say: not marked, or historic or archived, which have a notice of their own.
    /// An instance that sends no number (an older one, or for somebody who may not edit) never gets a Confirm.
    init?(meta: BoulderMeta?, isHistoric: Bool, isArchived: Bool) {
        guard let meta, meta.needsReview, !isHistoric, !isArchived else {
            return nil
        }
        if let moved = meta.movedHolds, moved > 0 {
            self = .moved(moved, mayArchive: meta.canArchive == true)
        } else {
            self = .marked(mayConfirm: meta.canEdit && meta.movedHolds == 0)
        }
    }

    var title: String {
        switch self {
        case .marked: "This boulder is marked for review."
        case .moved(1, _): "A hold of this boulder moved or was not found again when the panels were updated."
        case .moved(let count, _): "\(count) holds of this boulder moved or were not found again when the panels were updated."
        }
    }

    var mayConfirm: Bool {
        self == .marked(mayConfirm: true)
    }

    var mayArchive: Bool {
        if case .moved(_, mayArchive: true) = self {
            return true
        }
        return false
    }
}
