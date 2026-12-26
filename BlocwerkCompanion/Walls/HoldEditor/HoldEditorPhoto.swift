import UIKit

/// The photo the hold editor's holds are on: a wall's, read by its hash, or one that is given.
enum HoldEditorPhoto {
    case wall(UUID, sha: String?)
    case given(UIImage)
}
