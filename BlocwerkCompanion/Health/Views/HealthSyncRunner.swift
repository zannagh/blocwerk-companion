import SwiftUI

/// Runs the Health match when the app opens or comes back to the front, and when a session starts or ends. Failures are
/// silent: the next occasion tries again.
struct HealthSyncRunner: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(AppLock.self) private var appLock
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.healthSync) private var sync
    @State private var sessionChanges = 0

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in sessionChanges += 1 }
            .task(id: key) { await run() }
    }

    private var key: HealthSyncRunKey {
        HealthSyncRunKey(
            instance: instances.client?.baseURL, ready: auth.state.isSignedIn && !appLock.isLocked && scenePhase == .active,
            sessionChanges: sessionChanges)
    }

    private func run() async {
        guard key.ready, let client = instances.client else {
            return
        }
        if let changed = try? await sync.run(APIHealthService(client: client)), changed > 0 {
            NotificationCenter.default.post(name: .healthTimesChanged, object: nil)
        }
    }
}
