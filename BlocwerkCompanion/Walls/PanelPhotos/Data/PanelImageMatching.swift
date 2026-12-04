import Foundation

/// Compares a new photo with the panels' old photos.
protocol PanelImageMatching: Sendable {
    /// How different `photo` is from each old photo. Throws when the photos cannot all be compared.
    func distances(from photo: URL, to references: [PanelCell: Data]) async throws -> [PanelCell: Double]
}
