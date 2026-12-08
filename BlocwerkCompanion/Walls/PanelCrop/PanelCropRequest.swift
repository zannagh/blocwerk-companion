import Foundation

/// The body of a crop: the rectangle, the revision it was drawn on, and whether cutting holds off was confirmed.
struct PanelCropRequest: Encodable, Equatable, Sendable {
    let left: Double
    let top: Double
    let width: Double
    let height: Double
    var photoRevision: Int?
    var confirmRemovals = false

    init(_ rect: PanelCropRect, photoRevision: Int? = nil, confirmRemovals: Bool = false) {
        left = rect.left
        top = rect.top
        width = rect.width
        height = rect.height
        self.photoRevision = photoRevision
        self.confirmRemovals = confirmRemovals
    }
}
