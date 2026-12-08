import Foundation
import Synchronization

/// Keeps the background session from starting a file's next chunk while a stop or the launch sweep runs. A chain step
/// runs whole under the gate's lock, so `hold()` returns only once a step already under way has started its task (a
/// stop that cancels after it finds that task); while held, no step starts at all.
final class ScanChainGate: Sendable {
    private let holds = Mutex(0)

    /// Runs `step` unless the gate is held; answers whether it ran.
    @discardableResult
    func whenOpen(_ step: () -> Void) -> Bool {
        holds.withLock { holds in
            guard holds == 0 else {
                return false
            }
            step()
            return true
        }
    }

    func hold() {
        holds.withLock { $0 += 1 }
    }

    func release() {
        holds.withLock { $0 = max($0 - 1, 0) }
    }

    var isHeld: Bool {
        holds.withLock { $0 > 0 }
    }
}
