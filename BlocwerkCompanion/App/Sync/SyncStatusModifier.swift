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
                        dismiss: { SyncSources.dismiss(instance: instances.active, uploads: uploads) },
                        dismissOne: { SyncSources.dismiss($0, instance: instances.active, uploads: uploads) })
                        .transition(.opacity)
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
                    try? await Task.sleep(for: .seconds(1))
                }
            }
    }

    private func snapshot() -> SyncSnapshot {
        if let sample = DebugLaunch.syncSample {
            return sample
        }
        return SyncSources.read(
            instance: instances.active, isSignedIn: auth.state.isSignedIn, isOnline: connectivity.isOnline,
            queue: SyncSources.queue(for: instances.active), jobs: uploads.jobs)
    }
}
