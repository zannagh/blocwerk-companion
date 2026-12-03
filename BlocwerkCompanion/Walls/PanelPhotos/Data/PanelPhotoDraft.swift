import Foundation

/// A wall update being prepared on this iPhone: the new photos, what the reader said about each, and the instance's
/// run they go to.
struct PanelPhotoDraft: Codable, Hashable, Sendable {
    let wallId: UUID
    /// Who took the photos; nil while the instance has not said who is signed in.
    var ownerId: UUID?
    var answers: [PanelPhotoAnswer] = []
    /// Panels the reader said keep their old photo.
    var kept: Set<PanelCell> = []
    /// Photos not answered yet, oldest first.
    var waiting: [String] = []
    /// The instance's update run these photos are sent to.
    var runId: UUID?

    var photoCount: Int {
        answers.count + waiting.count
    }

    var isEmpty: Bool {
        photoCount == 0 && kept.isEmpty
    }

    func answer(for cell: PanelCell) -> PanelPhotoAnswer? {
        answers.first { $0.cell == cell }
    }

    /// Another account's photos are never shown; with either account unknown they count as the reader's own.
    func belongs(to reader: UUID?) -> Bool {
        guard let reader, let ownerId else {
            return true
        }
        return reader == ownerId
    }
}
