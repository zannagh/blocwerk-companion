import Foundation

/// One photo of the package in the panel: whether it goes with the processing, and its panel.
struct ScanProcessPhoto: Identifiable, Hashable, Sendable {
    static let panelRange = -100...100

    let file: String
    var use: Bool
    var col: Int
    var row: Int

    var id: String { file }

    /// As the web: a photo is ticked when the manifest gives it a panel.
    init(_ photo: ScanPanelPhoto) {
        file = photo.file ?? ""
        use = photo.col != nil
        col = photo.col ?? 0
        row = photo.row ?? 0
    }

    var sent: ScanPanelPhoto {
        ScanPanelPhoto(file: file, col: col, row: row)
    }
}
