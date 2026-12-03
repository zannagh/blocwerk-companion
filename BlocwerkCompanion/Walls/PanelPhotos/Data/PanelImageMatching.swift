import Foundation

/// Compares a new photo with the panels' old photos.
protocol PanelImageMatching: Sendable {
    /// How different `photo` is from each old photo; a photo that cannot be compared is left out.
    func distances(from photo: URL, to references: [PanelCell: Data]) async -> [PanelCell: Double]
}
