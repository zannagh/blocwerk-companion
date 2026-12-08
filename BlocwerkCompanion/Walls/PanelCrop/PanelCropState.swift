import Foundation

/// `GET …/crop`: whether the panel photo is cropped, and the revision a crop must be drawn on.
struct PanelCropState: Decodable, Equatable, Sendable {
    let isCropped: Bool
    let crop: PanelCropRect?
    let photoRevision: Int
    var removedHoldCount = 0
}
