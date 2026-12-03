import Foundation

/// A new photo and the panel the reader said it is for.
struct PanelPhotoAnswer: Codable, Hashable, Sendable {
    let cell: PanelCell
    /// The photo's file in the draft's folder.
    let file: String
    /// The panel's old photo when the reader answered; nil for an empty place.
    var basedOnSha: String?
    /// The instance's id of the photo, once it was sent.
    var photoId: UUID?

    /// The wall's photo for this panel changed after the answer: the reader must look again.
    func isOutdated(on places: [PanelPlace]) -> Bool {
        places.first { $0.cell == cell }?.sha != basedOnSha
    }
}
