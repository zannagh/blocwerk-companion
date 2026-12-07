import Foundation

/// A wall's scan view (`GET /api/walls/{w}/scan-view`, the server's `ScanViewDocument`): per live panel the zoom
/// tiles made from its photo's camera. Fields this app does not use are left out.
struct ScanViewDocument: Decodable, Sendable {
    let wallId: UUID
    let panels: [ScanViewPanel]
}
