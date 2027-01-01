import Foundation

/// Where the reader stands with their home wall, as far as that is known.
enum WallStanding: Equatable, Sendable {
    case member
    /// A public wall they are no member of: it opens read-only.
    case visitor
    /// Private again, or gone, and not one of the reader's walls: Home asks for another.
    case gone
    /// Not asked, or not answered: what was known stays, and else the wall counts as a member's.
    case unknown

    init(_ phase: AccessPhase) {
        self = switch phase {
        case .alreadyMember: .member
        case .canRequest, .pending, .notAccepted, .notTakingRequests: .visitor
        case .unknown: .unknown
        }
    }

    func isVisit(keeping known: Bool) -> Bool {
        switch self {
        case .visitor: true
        case .member, .gone: false
        case .unknown: known
        }
    }

    /// A wall just chosen; `own` is `nil` while the reader's walls are not read.
    static func choice(_ wallId: UUID?, own: [MeWall]?) -> WallStanding {
        guard let wallId, let own else {
            return .unknown
        }
        return own.contains { $0.id == wallId } ? .member : .visitor
    }

    /// The reader's own walls first: a member's wall is among them, and only another one is asked about, as few such
    /// questions are allowed for one address. "Unavailable" then means that the wall is gone or closed to the reader.
    static func read(_ wallId: UUID?, access: AccessRequestAPI?, service: any ProfileService) async -> WallStanding {
        guard let wallId, let access, let own = try? await service.walls() else {
            return .unknown
        }
        if own.contains(where: { $0.id == wallId }) {
            return .member
        }
        do {
            return WallStanding(try await access.state(of: wallId).phase)
        } catch AccessRequestFailure.unavailable {
            return .gone
        } catch {
            return .unknown
        }
    }
}
