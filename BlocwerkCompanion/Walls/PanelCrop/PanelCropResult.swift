import Foundation

/// The answer of a crop or its undo.
struct PanelCropResult: Decodable, Equatable, Sendable {
    let applied: Bool
    let preview: PanelCropPreview
    let photoRevision: Int
    let historicBoulderCount: Int
    let revertedFromJournal: Bool
    let holdsNotRestored: Int
}
