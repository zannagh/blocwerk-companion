import SwiftUI

/// Keeps this iPhone's push token registered with the active instance (after unlock, when signed in, whenever the
/// token, key, instance or iOS's answer changes, and on each return to the app), and shows the in-app offer to turn
/// notifications on when `PushCenter` raises it.
struct PushRunner: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(AppLock.self) private var appLock
    @Environment(\.scenePhase) private var scenePhase
    @State private var push = PushCenter.shared

    func body(content: Content) -> some View {
        @Bindable var push = push
        content
            .task(id: key) { await run() }
            .sheet(isPresented: $push.offersPermission) {
                PushOfferSheet(push: push)
                    .presentationDetents([.medium])
            }
    }

    private var key: PushRunKey {
        PushRunKey(
            instance: instances.active,
            keyTag: auth.state.isSignedIn ? auth.panelPhotoOwner.keyTag : nil,
            token: push.token,
            isOn: push.isOn,
            ready: !appLock.isLocked && scenePhase == .active)
    }

    private func run() async {
        push.activeInstance = instances.active
        push.knownInstances = instances.instances
        guard key.ready else {
            return
        }
        await push.refresh()
        await push.sync(client: instances.client, instance: key.instance, keyTag: key.keyTag)
    }
}

/// What the registration depends on; a change runs it again.
struct PushRunKey: Hashable {
    let instance: URL?
    let keyTag: String?
    let token: String?
    let isOn: Bool
    let ready: Bool
}
