import Foundation
import Network
import Observation

/// Whether this iPhone has a network path (Wi-Fi, cellular or wired), watched for as long as the app runs.
@MainActor
@Observable
final class ConnectivityMonitor {
    private(set) var isOnline = true

    @ObservationIgnored private var monitor: NWPathMonitor?

    func start() {
        guard monitor == nil else {
            return
        }
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor in self?.isOnline = online }
        }
        monitor.start(queue: DispatchQueue(label: "app.blocwerk.companion.connectivity"))
        self.monitor = monitor
    }

    func stop() {
        monitor?.cancel()
        monitor = nil
    }

    /// For tests and screenshots.
    func set(isOnline: Bool) {
        self.isOnline = isOnline
    }
}
