import Synchronization

/// A server that is away until turned off.
final class AwaySwitch: Sendable {
    private let away = Mutex(true)

    var isOn: Bool {
        away.withLock { $0 }
    }

    func turnOff() {
        away.withLock { $0 = false }
    }
}
