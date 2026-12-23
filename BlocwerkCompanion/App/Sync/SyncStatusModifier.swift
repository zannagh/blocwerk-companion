import SwiftUI

extension EnvironmentValues {
    /// The connection pill's model; a screen can `flash` a passing message in it ("TopLogger synced").
    @Entry var syncStatus: SyncStatusModel?
}

extension View {
    /// Adds the connection and sync pill above the view's bottom edge. `openProfile` is where its Sign in goes.
    func syncStatusPill(openProfile: @escaping () -> Void) -> some View {
        modifier(SyncStatusModifier(openProfile: openProfile))
    }
}

/// Watches the connection and the queues of the active instance once a second while the app is in use, and floats the
/// pill over the view's bottom edge.
struct SyncStatusModifier: ViewModifier {
    let openProfile: () -> Void

    @State private var model = SyncStatusModel()
    @State private var connectivity = ConnectivityMonitor()
    @State private var maintenance: SyncMaintenance?
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(UploadCenter.self) private var uploads
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .environment(\.syncStatus, model)
            .overlay(alignment: .bottomTrailing) {
                if let pill = model.pill {
                    SyncPillView(
                        state: pill, isExpanded: $model.isExpanded, signIn: openProfile,
                        retry: { SyncSources.retry(instance: instances.active) },
                        dismiss: { SyncSources.dismiss(instance: instances.active, uploads: uploads, reader: auth.markReader) },
                        dismissOne: { SyncSources.dismiss($0, instance: instances.active, uploads: uploads) })
                        .transition(.opacity)
                }
            }
            .task(id: AliveKey(instance: instances.active, phase: scenePhase)) {
                guard scenePhase == .active, DebugLaunch.syncSample == nil else {
                    return
                }
                // A deploy is announced a little ahead: ask every 20 s, and every 5 s while one is announced.
                while !Task.isCancelled {
                    maintenance = await AliveWatcher.read(instance: instances.active)
                    try? await Task.sleep(for: .seconds(maintenance == nil ? 20 : 5))
                }
            }
            .task(id: scenePhase) {
                guard scenePhase == .active else {
                    return
                }
                connectivity.start()
                model.isExpanded = model.isExpanded || DebugLaunch.syncExpanded
                while !Task.isCancelled {
                    model.update(snapshot())
                    // After the reading, so that "uploaded" does not cover it.
                    if let sentence = SyncSources.queue(for: instances.active)?.takeNotice() {
                        model.flash(sentence, tone: .warn, lifetime: 10)
                        AccessibilityNotification.Announcement(sentence).post()
                    }
                    try? await Task.sleep(for: .seconds(1))
                }
            }
    }

    private func snapshot() -> SyncSnapshot {
        if let sample = DebugLaunch.syncSample {
            return sample
        }
        var snapshot = SyncSources.read(
            instance: instances.active, isSignedIn: auth.state.isSignedIn, isOnline: connectivity.isOnline,
            queue: SyncSources.queue(for: instances.active), reader: auth.markReader, jobs: uploads.jobs)
        snapshot.maintenance = maintenance
        return snapshot
    }

    private struct AliveKey: Hashable {
        let instance: URL?
        let phase: ScenePhase
    }
}
