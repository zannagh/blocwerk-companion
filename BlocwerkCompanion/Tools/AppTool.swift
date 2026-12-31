import Foundation

/// One entry on the Tools page. A native tool opens in the app; a web tool opens the same page
/// of the instance. Making a web tool native means changing its case in `destination`.
enum AppTool: String, CaseIterable, Hashable {
    case wallScan = "wall-scan"
    case holdScan = "hold-scan"
    case volumeCalculator = "volume-calculator"
    case angleWedge = "angle-wedge"
    case wallTraining = "wall-training"

    enum Destination {
        case native
        case web(path: String)
    }

    var title: String {
        switch self {
        case .wallScan: "Wall scan"
        case .holdScan: "Scan a hold"
        case .volumeCalculator: "Volume Calculator"
        case .angleWedge: "Angle Change Wedge"
        case .wallTraining: "Wall Training"
        }
    }

    var symbol: String {
        switch self {
        case .wallScan: "camera.viewfinder"
        case .holdScan: "rotate.3d"
        case .volumeCalculator: "triangle"
        case .angleWedge: "righttriangle"
        case .wallTraining: "photo.badge.checkmark"
        }
    }

    var destination: Destination {
        switch self {
        case .wallScan, .holdScan, .volumeCalculator, .angleWedge, .wallTraining: .native
        }
    }
}
