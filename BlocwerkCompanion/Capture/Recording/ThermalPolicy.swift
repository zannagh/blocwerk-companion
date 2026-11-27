import Foundation

/// How capture reacts to the device getting hot.
enum ThermalPolicy: Equatable, Sendable {
    case normal
    case throttled
    case stop

    init(_ state: ProcessInfo.ThermalState) {
        switch state {
        case .nominal, .fair: self = .normal
        case .serious: self = .throttled
        case .critical: self = .stop
        @unknown default: self = .throttled
        }
    }

    /// Stretches the pause between depth samples. The video keeps its frame rate.
    var intervalScale: Double {
        self == .normal ? 1 : 3
    }

    var warning: String? {
        switch self {
        case .normal: nil
        case .throttled: "iPhone is hot: less depth, mesh overlay off."
        case .stop: "iPhone is too hot: recording stopped. Let it cool down."
        }
    }
}
