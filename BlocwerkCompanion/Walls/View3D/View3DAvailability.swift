import Foundation

/// The answer of `GET /api/v1/walls/{w}/view3d`.
struct View3DAvailability: Codable, Equatable, Sendable {
    let status: View3DStatus
}
