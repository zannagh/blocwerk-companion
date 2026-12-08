import Foundation

/// What a visitor link is for this device (`GET /api/v1/visit/{token}`, and the answer of starting it).
struct VisitLinkResponse: Decodable, Equatable, Sendable {
    let state: VisitState
    /// The wall, once this device may go there (GoToWall).
    let wallId: UUID?
    let wallName: String?
    /// When the link, or once started the visit, ends.
    let expiresAt: Date?
    /// While the link can be used: the header and token to start it with.
    let antiforgery: VisitAntiforgery?
}
