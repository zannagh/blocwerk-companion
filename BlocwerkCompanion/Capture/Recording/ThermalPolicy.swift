import Foundation

/// How capture reacts to the device getting hot. The prototype writes one 4K segment and cannot
/// lower the resolution within it, so recording stops from `.serious` on.
enum ThermalPolicy: Equatable, Sendable {
    case normal
    case stop

    init(_ state: ProcessInfo.ThermalState) {
        switch state {
        case .nominal, .fair: self = .normal
        case .serious, .critical: self = .stop
        @unknown default: self = .stop
        }
    }

    var warning: String? {
        self == .stop ? "iPhone is hot: let it cool down before recording." : nil
    }

    static let stopMessage = "Recording paused: the iPhone got too hot. Finish, or resume once it has cooled down."
}
