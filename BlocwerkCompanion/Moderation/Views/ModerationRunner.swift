import SwiftUI

/// Opens the signed-in account's block list and reported items, and reads the block list from the instance when the
/// account or instance changes and when the app comes back to the front. The account is the one remembered for the
/// stored key until the instance names it, so the filtering holds from launch and offline.
struct ModerationRunner: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(ModerationStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onChange(of: namedAccount, initial: true) { _, account in
                if let account, let instance = instances.client?.baseURL {
                    ModerationAccounts.remember(account, instance: instance, keyTag: auth.panelPhotoOwner.keyTag)
                }
            }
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

    /// The account the instance named for the current key; nil until it answered.
    private var namedAccount: UUID? {
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    private var scope: String? {
        let instance = instances.client?.baseURL
        return ModerationStore.scope(instance: instance, accountId: ModerationAccounts.reader(auth: auth, instance: instance))
    }

    private var service: (any ModerationService)? {
        scope == nil ? nil : ModerationServices.current(instances: instances)
    }
}
