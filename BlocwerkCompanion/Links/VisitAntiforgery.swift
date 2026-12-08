import Foundation

/// The antiforgery pair a start needs: send `token` in the header `header`.
struct VisitAntiforgery: Decodable, Equatable, Sendable {
    let header: String
    let token: String?
}
