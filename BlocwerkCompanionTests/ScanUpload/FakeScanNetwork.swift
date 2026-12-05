import Foundation
import Synchronization
@testable import Blocwerk

/// A network the test switches: every stream gets the current one first, then each change.
final class FakeScanNetwork: ScanNetworkWatching {
    private let state: Mutex<(current: ScanNetwork, streams: [AsyncStream<ScanNetwork>.Continuation])>

    init(_ current: ScanNetwork = .wifi) {
        state = Mutex((current, []))
    }

    func updates() -> AsyncStream<ScanNetwork> {
        AsyncStream { continuation in
            let current = state.withLock { s in
                s.streams.append(continuation)
                return s.current
            }
            continuation.yield(current)
        }
    }

    func set(_ network: ScanNetwork) {
        let streams = state.withLock { s in
            s.current = network
            return s.streams
        }
        streams.forEach { $0.yield(network) }
    }
}
