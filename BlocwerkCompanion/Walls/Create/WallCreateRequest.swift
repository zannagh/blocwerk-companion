import Foundation

/// The body of `POST /api/v1/walls`: the web's "+ New Wall" form without the photo, which follows with
/// `PUT …/photo`. `clientRequestId` makes a retry answer the wall the first request made, never a second wall.
struct WallCreateRequest: Codable, Equatable, Sendable {
    let clientRequestId: UUID
    let name: String
    /// Left out when blank.
    let description: String?
    let angle: Int
}
