import SwiftUI

/// Asks again for a demo that could not be loaded, by itself (`DemoRetry`): after a growing wait, when the app comes back
/// to the foreground, and when the network comes back. The failed screen stays up while it is asked.
struct DemoAutoRetry: ViewModifier {
    var network: any ScanNetworkWatching = ScanNetworkWatcher()

    @Environment(DemoWallReader.self) private var demoWall
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .task(id: RetryKey(state: demoWall.state, failures: demoWall.failures)) { await retryAfterWait() }
            .onChange(of: phase) {
                if phase == .active {
                    retryNow()
                }
            }
            .task { await retryWhenTheNetworkReturns() }
    }

    private func retryAfterWait() async {
        guard case .failed = demoWall.state else {
            return
        }
        try? await Task.sleep(for: DemoRetry.delay(afterFailures: demoWall.failures))
        if !Task.isCancelled {
            retryNow()
        }
    }

    private func retryWhenTheNetworkReturns() async {
        var last: ScanNetwork?
        for await current in network.updates() {
            if DemoRetry.networkReturned(from: last, to: current) {
                retryNow()
            }
            last = current
        }
    }

    /// Outside the view's tasks: the waiting task is replaced when the state changes, which must not cancel the ask.
    private func retryNow() {
        Task { await demoWall.retry() }
    }

    private struct RetryKey: Equatable {
        let state: DemoWallState
        let failures: Int
    }
}
