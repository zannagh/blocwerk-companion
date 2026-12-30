import Foundation

/// The body of `POST /api/v1/gyms/{g}/walls`: a new wall, and the three points its owner confirms, since a gym's wall is
/// public from the start.
struct GymWallCreateRequest: Codable, Equatable, Sendable {
    let clientRequestId: UUID
    let name: String
    /// Left out when blank.
    let description: String?
    let angle: Int
    let visitorsSeeTheWall: Bool
    let photosLookedOver: Bool
    let settersAgreed: Bool

    init(_ wall: WallCreateRequest, confirmed checklist: PublicWallChecklist) {
        clientRequestId = wall.clientRequestId
        name = wall.name
        description = wall.description
        angle = wall.angle
        visitorsSeeTheWall = checklist.visitorsSee
        photosLookedOver = checklist.photosLookedOver
        settersAgreed = checklist.membersKnow
    }
}
