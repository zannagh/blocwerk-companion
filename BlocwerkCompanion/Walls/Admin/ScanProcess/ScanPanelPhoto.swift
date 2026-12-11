import Foundation

/// One photo of a scan package with its panel (`col`/`row` nil while not known), as the server's `ScanPanelPhoto`.
struct ScanPanelPhoto: Codable, Hashable, Sendable {
    let file: String?
    let col: Int?
    let row: Int?
}
