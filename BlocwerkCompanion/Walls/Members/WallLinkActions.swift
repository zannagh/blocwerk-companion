import Foundation
import Observation

/// Invite and Visit: makes the link on the instance and hands it to the share sheet.
@MainActor
@Observable
final class WallLinkActions {
    enum Kind { case invite, visit }

    private(set) var working: Kind?
    var shared: SharedWallLink?
    var notice: String?

    func share(_ kind: Kind, wallId: UUID, service: (any WallMembersService)?) async {
        guard let service, working == nil else {
            return
        }
        working = kind
        defer { working = nil }
        do {
            let link = kind == .invite ? try await service.inviteLink(for: wallId) : try await service.visitLink(for: wallId)
            shared = SharedWallLink(url: link.url)
        } catch is CancellationError {
            return
        } catch {
            notice = Self.message(for: error, kind: kind)
        }
    }

    static func message(for error: any Error, kind: Kind) -> String {
        if case APIError.status(let status) = error {
            if status == 429 {
                return "You have made 20 visitor links this hour. Try again later."
            }
            if status == 403 || status == 404 {
                return "Only wall members can make this link."
            }
        }
        return "Could not make the \(kind == .invite ? "invite" : "visitor") link. Check your connection and try again."
    }
}
