import Foundation
import Observation

/// Invite and Visit: makes the link on the instance and hands it to the share sheet.
@MainActor
@Observable
final class WallLinkActions {
    private(set) var working: WallLinkKind?
    var shared: SharedWallLink?
    var notice: String?

    func share(_ kind: WallLinkKind, wallId: UUID, service: (any WallMembersService)?) async {
        guard let service, working == nil else {
            return
        }
        working = kind
        defer { working = nil }
        do {
            let link = kind == .invite ? try await service.inviteLink(for: wallId) : try await service.visitLink(for: wallId)
            shared = SharedWallLink(url: link.url, note: kind == .visit ? Self.visitNote(expiresAt: link.expiresAt) : nil)
        } catch is CancellationError {
            return
        } catch {
            notice = Self.message(for: error, kind: kind)
        }
    }

    /// The web's "Visitor link" dialog text: who may use it, how, and until when.
    static func visitNote(expiresAt: Date?) -> String {
        let until = expiresAt.map { ", until \($0.formatted(date: .abbreviated, time: .shortened))" } ?? ""
        return "Whoever opens this link first can look around the wall as a guest, read-only\(until). It works once."
    }

    static func message(for error: any Error, kind: WallLinkKind) -> String {
        if case APIError.rateLimited(let retryAfter) = error {
            // Only visitor links have the 20-an-hour cap; any other route says how long to wait.
            if kind == .visit {
                return "You have made 20 visitor links this hour. Try again later."
            }
            return retryAfter.map { "Too many requests. Try again in \($0) seconds." } ?? "Too many requests. Try again in a moment."
        }
        if case APIError.status(let status) = error, status == 403 || status == 404 {
            return "Only wall members can make this link."
        }
        return "Could not make the \(kind == .invite ? "invite" : "visitor") link. Check your connection and try again."
    }
}
