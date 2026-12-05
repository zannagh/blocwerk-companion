import Foundation

/// A photo taken with the scan and the panel it shows (`panelPhotos` in the manifest): (0, 0) is the wall's centre
/// panel, columns to the right, rows downwards. Without a panel (not answered yet) it is set on the web later.
struct ManifestPanelPhoto: Codable, Equatable, Sendable {
    /// `photos/<name>.jpg`, listed in `files`.
    var file: String
    var col: Int?
    var row: Int?
}
