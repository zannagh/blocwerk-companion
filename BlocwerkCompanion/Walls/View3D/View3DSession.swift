import Foundation

/// A short-lived, signed viewer URL for one wall's 3D page (`POST /api/v1/walls/{w}/view3d/session`). It carries no
/// device key: the web view only ever sees this URL, which opens the 3D view and nothing else.
struct View3DSession: Codable, Equatable, Sendable {
    let url: URL
    /// When the URL stops working if it was not opened; nil when the instance did not say.
    let expiresAt: Date?

    func isFresh(at now: Date) -> Bool {
        expiresAt.map { $0 > now.addingTimeInterval(5) } ?? true
    }
}
