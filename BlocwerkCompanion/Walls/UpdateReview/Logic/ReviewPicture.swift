import Foundation

/// One picture of a review item on its card, as the web's `ReviewItemCard` picks them: the old photo for an item about
/// an old hold, the new photo unless the spot is still being worked out, and the 3D texture for the cards that asked the
/// 3D model.
struct ReviewPicture: Equatable, Identifiable, Sendable {
    let view: UpdateCropView
    let caption: String
    /// An old hold whose spot on the new photo is not known yet: no guess (it could show bare wall beside the hold).
    var isPending = false

    var id: String {
        view.rawValue
    }

    static func of(_ item: ReviewItem) -> [ReviewPicture] {
        var pictures: [ReviewPicture] = []
        if item.oldHoldId != nil {
            pictures.append(ReviewPicture(view: .old, caption: "Old photo"))
        }
        pictures.append(ReviewPicture(view: .new, caption: "New photo", isPending: item.key.hasPrefix("k-") && item.x == nil))
        if item.key.hasPrefix("c-"), item.group == .possiblyRemoved || item.group == .conflicting3D {
            pictures.append(ReviewPicture(view: .model, caption: "3D texture"))
        }
        return pictures
    }

    static let pendingText = "Where it is on the new photo is still being worked out."
}
