import SwiftUI

/// Runs the Health match, then "Save to Health", when the app opens or comes back to the front, when a session starts or
/// ends, and when an activity is edited. Failures are
/// silent: the next occasion tries again.
struct HealthSyncRunner: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(AppLock.self) private var appLock
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.healthSync) private var sync
    @Environment(\.healthSaver) private var saver
    @State private var sessionChanges = 0

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: .climbingSessionEnded)) { note in
                if let ended = note.object as? HealthEndedSession, let service = APIHealthService.current(instances, auth) {
                    try? saver.noteEnded(ended, service)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in sessionChanges += 1 }
            .onReceive(NotificationCenter.default.publisher(for: .activityEdited)) { _ in sessionChanges += 1 }
            .task(id: key) { await run() }
    }

    private var key: HealthSyncRunKey {
        HealthSyncRunKey(
            instance: instances.client?.baseURL, account: APIHealthService.current(instances, auth)?.accountId, ready: auth.state.isSignedIn && !appLock.isLocked && scenePhase == .active,
            sessionChanges: sessionChanges)
    }

    private func run() async {
        guard key.ready, let service = APIHealthService.current(instances, auth) else {
            return
        }
        HealthBackgroundAccount.remember(service.accountId, on: service.client.baseURL, defaults: auth.backgroundAccounts)
        if let changed = try? await sync.run(service), changed > 0 {
            NotificationCenter.default.post(name: .healthTimesChanged, object: nil)
        }
        // Saving switched on by an earlier build: energy and body weight are asked for once, here.
        try? await saver.askForNewTypes(service)
        // While the app stays open: once the wait for a Watch workout is over, look again.
        while !Task.isCancelled, let due = await save(service) {
            try? await Task.sleep(for: .seconds(max(30, due.timeIntervalSinceNow + 1)))
        }
    }

    /// When to look again: also after a run that failed part of the way, so a fresh session still gets its turn.
    private func save(_ service: any HealthService) async -> Date? {
        do {
            return try await saver.run(service)
        } catch let failure as HealthSaveFailure {
            return failure.next
        } catch {
            return nil
        }
    }
}
