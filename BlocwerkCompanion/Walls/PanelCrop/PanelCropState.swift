import Foundation

/// `GET …/crop`: whether the panel photo is cropped, and the revision a crop must be drawn on.
struct PanelCropState: Decodable, Equatable, Sendable {
    let isCropped: Bool
    let crop: PanelCropRect?
    let photoRevision: Int
    var removedHoldCount = 0
    /// Saving a crop takes back the training photo made from this panel's photo; nil from an instance without one.
    var takesTrainingPhotoBack: Bool? = nil
}
