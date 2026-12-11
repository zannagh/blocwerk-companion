import Foundation

/// Which picture of a review item or look-over finding: the old photo, the new photo, or the 3D texture.
enum UpdateCropView: String, Sendable {
    case old
    case new
    case model
}
