import SwiftUI

/// Asks before joining a wall from an invite link opened in the app: names the wall (when the instance says) and the
/// instance, switches instance first when the link is for another known one, then opens the wall. While the reader
/// cannot join (the demo wall, read with no account) the invite stays pending and is offered after the sign-in.
struct JoinInviteModifier: ViewModifier {
    let model: JoinWallModel
    let canJoin: Bool
    let openWall: (UUID) -> Void

    @Environment(InstanceStore.self) private var instances

    func body(content: Content) -> some View {
        content
            // Only the buttons drop the invite: SwiftUI also resets the binding when the alert cannot be shown (signed
            // in on Profile while this tab is hidden), and the invite has to wait for the Walls tab then.
            .alert(title, isPresented: Binding(get: { model.offered(canJoin: canJoin) != nil }, set: { _ in })) {
                Button(model.pending?.switchTo == nil ? "Join" : "Switch and join") { confirm() }
                Button("Cancel", role: .cancel) { model.dismissPending() }
            } message: {
                Text(message)
            }
            .task(id: model.offered(canJoin: canJoin)) {
                await model.loadPreview(service: WallMembersServices.current(instances: instances), canJoin: canJoin)
            }
    }

    private var title: String {
        model.pending?.switchTo == nil ? "Join this wall?" : "Switch instance and join?"
    }

    private var message: String {
        guard let pending = model.pending else {
            return ""
        }
        var lines: [String] = []
        if pending.openedBeforeSignIn {
            lines.append("You opened an invite link before signing in.")
        }
        let host = (pending.switchTo ?? instances.active)?.host() ?? "this instance"
        if let preview = model.preview {
            lines.append("Join \u{201C}\(preview.name)\u{201D} (\(preview.memberCount) member\(preview.memberCount == 1 ? "" : "s")) on \(host)? You will become a member.")
        } else if pending.switchTo != nil {
            lines.append("This invite link is for \(host). The app switches to it, then asks you to join.")
        } else {
            lines.append("Someone sent you an invite link to a wall on \(host). You will become a member.")
        }
        return lines.joined(separator: "\n")
    }

    private func confirm() {
        guard let pending = model.pending else {
            return
        }
        if let instance = pending.switchTo {
            // Switching is the yes to the host; the prompt comes back for the join on that instance.
            model.pending = PendingInvite(token: pending.token, switchTo: nil, openedBeforeSignIn: pending.openedBeforeSignIn)
            Task { await instances.activate(instance) }
            return
        }
        model.dismissPending()
        Task {
            if let joined = await model.join(token: pending.token, service: WallMembersServices.current(instances: instances)) {
                openWall(joined.wallId)
            }
        }
    }
}

extension View {
    func joinInvites(_ model: JoinWallModel, canJoin: Bool, openWall: @escaping (UUID) -> Void) -> some View {
        modifier(JoinInviteModifier(model: model, canJoin: canJoin, openWall: openWall))
    }
}
