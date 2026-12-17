import SwiftUI

/// Opens the signed-in account's block list and reported items, and reads the block list from the instance when the
/// account or instance changes and when the app comes back to the front.
struct ModerationRunner: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(ModerationStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .task(id: scope) {
                store.open(scope: scope)
                await store.refresh(from: service)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { await store.refresh(from: service) }
                }
            }
    }

    private var scope: String? {
        guard case .signedIn(let account?) = auth.state else {
            return nil
        }
        return ModerationStore.scope(instance: instances.client?.baseURL, accountId: account.id)
    }

    private var service: (any ModerationService)? {
        scope == nil ? nil : ModerationServices.current(instances: instances)
    }
}
