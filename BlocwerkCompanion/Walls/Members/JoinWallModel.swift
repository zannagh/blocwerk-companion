import Foundation
import Observation

/// Joining a wall with an invite link someone pasted or opened.
@MainActor
@Observable
final class JoinWallModel {
    var text = ""
    private(set) var isJoining = false
    var notice: String?
    /// A token from a link opened in the app, waiting for the member to confirm.
    var pendingToken: String?

    /// The wall joined, or nil with `notice` saying why not. Joining again is a no-op on the instance.
    func join(_ input: String, service: (any WallMembersService)?) async -> JoinedWall? {
        guard let token = InviteLinkParser.token(from: input) else {
            notice = "That is not an invite link."
            return nil
        }
        guard let service, !isJoining else {
            return nil
        }
        isJoining = true
        defer { isJoining = false }
        do {
            let joined = try await service.join(token: token)
            text = ""
            notice = nil
            return joined
        } catch is CancellationError {
            return nil
        } catch {
            notice = Self.message(for: error)
            return nil
        }
    }

    func receive(_ url: URL) {
        if let token = InviteLinkParser.token(in: url) {
            pendingToken = token
        }
    }

    static func message(for error: any Error) -> String {
        if case APIError.status(let status) = error, status == 404 {
            return "This invite link does not work any more. Ask for a new one."
        }
        return "Could not join the wall. Check your connection and try again."
    }
}
