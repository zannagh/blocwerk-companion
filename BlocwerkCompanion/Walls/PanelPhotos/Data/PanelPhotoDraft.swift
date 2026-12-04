import Foundation

/// A wall update being prepared on this iPhone: the new photos, what the reader said about each, and the instance's
/// run they go to.
struct PanelPhotoDraft: Codable, Hashable, Sendable {
    let wallId: UUID
    /// Who took the photos.
    var owner: PanelPhotoOwner?
    var answers: [PanelPhotoAnswer] = []
    /// Panels the reader said keep their old photo.
    var kept: Set<PanelCell> = []
    /// Photos not answered yet, oldest first.
    var waiting: [String] = []
    /// The instance's update run these photos are sent to.
    var runId: UUID?
    /// When the photos were last sent. They stay here: the instance throws away an update nobody confirms.
    var sentAt: Date?

    var photoCount: Int {
        answers.count + waiting.count
    }

    func contains(_ file: String) -> Bool {
        waiting.contains(file) || answers.contains { $0.file == file }
    }

    var isEmpty: Bool {
        photoCount == 0 && kept.isEmpty
    }

    func answer(for cell: PanelCell) -> PanelPhotoAnswer? {
        answers.first { $0.cell == cell }
    }

    /// Takes over what a send learned about its photos, and nothing else: photos added meanwhile stay.
    mutating func adopt(_ sending: PanelPhotoDraft) {
        runId = sending.runId
        for index in answers.indices {
            answers[index].photoId = sending.answers.first { $0.file == answers[index].file }?.photoId
        }
    }
}
