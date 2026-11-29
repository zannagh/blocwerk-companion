import Foundation

/// The four volumes the calculator plans.
enum VolumeMode: String, CaseIterable, Identifiable {
    case pyramid
    case byAngle
    case diamond
    case roof

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pyramid: "Pyramid"
        case .byAngle: "By Angle"
        case .diamond: "Diamond"
        case .roof: "Roof"
        }
    }
}
