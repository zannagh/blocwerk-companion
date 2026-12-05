import Foundation
import Network

/// Watches the network for scan uploads: Wi-Fi, mobile data only, or none.
protocol ScanNetworkWatching: Sendable {
    /// The current network first, then every change.
    func updates() -> AsyncStream<ScanNetwork>
}

struct ScanNetworkWatcher: ScanNetworkWatching {
    func updates() -> AsyncStream<ScanNetwork> {
        AsyncStream { continuation in
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { path in
                continuation.yield(Self.network(of: path))
            }
            continuation.onTermination = { _ in monitor.cancel() }
            monitor.start(queue: DispatchQueue(label: "me.zannagh.blocwerk.scan-network"))
        }
    }

    static func network(of path: NWPath) -> ScanNetwork {
        guard path.status == .satisfied else {
            return .none
        }
        return path.isExpensive ? .cellular : .wifi
    }
}
