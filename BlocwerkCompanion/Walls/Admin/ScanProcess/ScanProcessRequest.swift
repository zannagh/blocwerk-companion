import Foundation

/// The body of `POST /api/walls/{w}/scans/{s}/process`: the photos to use, each with its panel.
struct ScanProcessRequest: Codable, Equatable, Sendable {
    let photos: [ScanPanelPhoto]
}
