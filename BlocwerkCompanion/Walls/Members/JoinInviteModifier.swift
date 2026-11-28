import SwiftUI

/// Asks before joining a wall from an invite link opened in the app, then opens the wall.
struct JoinInviteModifier: ViewModifier {
    let model: JoinWallModel
    let openWall: (UUID) -> Void

    @Environment(InstanceStore.self) private var instances

    func body(content: Content) -> some View {
        content.alert(
            "Join this wall?", isPresented: Binding(
                get: { model.pendingToken != nil },
                set: { if !$0 { model.pendingToken = nil } })
        ) {
            Button("Join") {
                guard let token = model.pendingToken else {
                    return
                }
                model.pendingToken = nil
                Task {
                    if let joined = await model.join(token, service: WallMembersServices.current(instances: instances)) {
                        openWall(joined.wallId)
                    }
                }
            }
            Button("Cancel", role: .cancel) { model.pendingToken = nil }
        } message: {
            Text("Someone sent you an invite link to a wall. You will become a member.")
        }
    }
}

extension View {
    func joinInvites(_ model: JoinWallModel, openWall: @escaping (UUID) -> Void) -> some View {
        modifier(JoinInviteModifier(model: model, openWall: openWall))
    }
}
