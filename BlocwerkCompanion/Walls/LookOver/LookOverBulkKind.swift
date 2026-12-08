import Foundation

/// The look-over's group actions, each its own route under `/api/walls/{w}/look-over/`.
enum LookOverBulkKind: String, Equatable, Sendable {
    case settle
    case keepUnchanged = "keep-unchanged"
    case removeUnused = "remove-unused"
    case addDetections = "add-detections"
}
