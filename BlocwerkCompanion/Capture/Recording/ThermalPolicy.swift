import Foundation

/// How capture reacts to the device getting hot. At `.serious` recording goes on and the mesh
/// overlay is hidden to save power; at `.critical` the segment is paused and saved.
enum ThermalPolicy: Equatable, Sendable {
    case normal
    case hot
    case stop

    init(_ state: ProcessInfo.ThermalState) {
        switch state {
        case .nominal, .fair: self = .normal
        case .serious: self = .hot
        case .critical: self = .stop
        @unknown default: self = .stop
        }
    }

    var warning: String? {
        switch self {
        case .normal: nil
        case .hot: "The device is hot: recording goes on, the coloured overlay is hidden. Keep it out of the sun."
        case .stop: "The device is hot: let it cool down before recording."
        }
    }

    static let stopMessage = "Recording paused: the device got too hot. Finish, or resume once it has cooled down."
}
