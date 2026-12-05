import Foundation

/// The network this iPhone has right now, as far as a scan upload cares.
enum ScanNetwork: Equatable, Sendable {
    /// Wi-Fi or wired, and not a personal hotspot.
    case wifi
    /// Only mobile data, or Wi-Fi from a personal hotspot.
    case cellular
    case none

    /// Whether an upload may send now. With mobile data off (the default) it waits for Wi-Fi.
    func allows(cellular: Bool) -> Bool {
        switch self {
        case .wifi:
            true
        case .cellular:
            cellular
        case .none:
            false
        }
    }
}
