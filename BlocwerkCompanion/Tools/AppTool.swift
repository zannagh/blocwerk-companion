import Foundation

/// One entry on the Tools page. A native tool opens in the app; a web tool opens the same page
/// of the instance. Making a web tool native means changing its case in `destination`.
enum AppTool: String, CaseIterable, Hashable {
    case wallScan = "wall-scan"
    case volumeCalculator = "volume-calculator"
    case angleWedge = "angle-wedge"

    enum Destination {
        case native
        case web(path: String)
    }

    var title: String {
        switch self {
        case .wallScan: "Wall scan"
        case .volumeCalculator: "Volume Calculator"
        case .angleWedge: "Angle Change Wedge"
        }
    }

    var symbol: String {
        switch self {
        case .wallScan: "camera.viewfinder"
        case .volumeCalculator: "triangle"
        case .angleWedge: "righttriangle"
        }
    }

    var destination: Destination {
        switch self {
        case .wallScan, .volumeCalculator, .angleWedge: .native
        }
    }
}
