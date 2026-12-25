import Foundation
import Observation

/// Joining a wall with an invite link someone pasted or opened.
@MainActor
@Observable
final class JoinWallModel {
    var text = ""
    private(set) var isJoining = false
    var notice: String?
    /// An invite waiting for the member to confirm (opened in the app, or pasted for another known instance).
    var pending: PendingInvite?
    /// What the pending invite is for, once the instance has said.
    private(set) var preview: JoinPreview?

    /// A pasted link: joins at once on the instance in use, asks first when the link names another known one, and
    /// refuses one for an instance the app does not know. The wall joined, or nil.
    func join(_ input: String, service: (any WallMembersService)?, active: URL?, known: [URL]) async -> JoinedWall? {
        guard let link = InviteLinkParser.parse(input) else {
            notice = "That is not an invite link."
            return nil
        }
        switch InviteDecision.decide(for: link, active: active, known: known) {
        case .join:
            return await join(token: link.token, service: service)
        case .switchTo(let url):
            notice = nil
            pending = PendingInvite(token: link.token, switchTo: url, origin: url)
            return nil
        case .refuse(let host):
            notice = Self.refusal(host)
            return nil
        }
    }

    /// Joins with a token already checked against the instance.
    func join(token: String, service: (any WallMembersService)?) async -> JoinedWall? {
        guard let service, !isJoining else {
            return nil
        }
        isJoining = true
        defer { isJoining = false }
        do {
            let joined = try await service.join(token: token)
            text = ""
            notice = nil
            NotificationCenter.default.post(name: .wallJoined, object: joined.wallId)
            return joined
        } catch is CancellationError {
            return nil
        } catch {
            notice = Self.message(for: error)
            return nil
        }
    }

    /// A link opened in the app. It waits for the member's yes, also across a sign-in.
    func receive(_ url: URL, active: URL?, known: [URL], signedIn: Bool) {
        guard let link = InviteLinkParser.parse(url) else {
            return
        }
        switch InviteDecision.decide(for: link, active: active, known: known) {
        case .join:
            pending = PendingInvite(token: link.token, openedBeforeSignIn: !signedIn, origin: active)
        case .switchTo(let instance):
            pending = PendingInvite(token: link.token, switchTo: instance, openedBeforeSignIn: !signedIn, origin: instance)
        case .refuse(let host):
            notice = Self.refusal(host)
        }
    }

    /// The invite to ask about now: none while the reader cannot join (no account), so it waits across the sign-in.
    func offered(canJoin: Bool, now: Date = Date()) -> PendingInvite? {
        guard canJoin, let pending, !pending.isExpired(at: now) else {
            return nil
        }
        return pending
    }

    /// Another instance is in use now: an invite for the old one is forgotten, not offered on the new one. One that
    /// still has to switch is kept (its yes is the switch).
    func instanceChanged(to active: URL?) {
        guard let pending, pending.switchTo == nil, pending.origin.flatMap(AppLink.authority(of:)) != active.flatMap(AppLink.authority(of:)) else {
            return
        }
        dismissPending()
    }

    func loadPreview(service: (any WallMembersService)?, canJoin: Bool) async {
        preview = nil
        guard canJoin, let token = pending?.token, pending?.switchTo == nil, let service else {
            return
        }
        preview = try? await service.preview(token: token)
    }

    func dismissPending() {
        pending = nil
        preview = nil
    }

    static func refusal(_ host: String) -> String {
        "This invite link is for \(host), which is not an instance this app knows. Add it under Profile > App settings first."
    }

    static func message(for error: any Error) -> String {
        if case APIError.status(let status) = error, status == 404 {
            return "This invite link does not work any more. Ask for a new one."
        }
        return "Could not join the wall. Check your connection and try again."
    }
}
