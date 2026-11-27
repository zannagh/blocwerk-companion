import Foundation

/// One entry on the Tools page. A native tool opens in the app; a web tool opens the same page
/// of the instance. Making a web tool native means changing its `webPath` case in `destination`.
enum AppTool: String, CaseIterable, Hashable {
    case wallScan = "wall-scan"
    case imageStitcher = "image-stitcher"
    case volumeCalculator = "volume-calculator"
    case angleWedge = "angle-wedge"

    enum Destination {
        case native
        case web(path: String)
    }

    var title: String {
        switch self {
        case .wallScan: "Wall scan"
        case .imageStitcher: "Stitch photos for a wall update"
        case .volumeCalculator: "Volume Calculator"
        case .angleWedge: "Angle Change Wedge"
        }
    }

    var symbol: String {
        switch self {
        case .wallScan: "camera.viewfinder"
        case .imageStitcher: "rectangle.3.group"
        case .volumeCalculator: "triangle"
        case .angleWedge: "righttriangle"
        }
    }

    var destination: Destination {
        switch self {
        case .wallScan: .native
        case .imageStitcher: .web(path: "/tools/image-stitcher")
        case .volumeCalculator: .web(path: "/guides/homewalls/volumes")
        case .angleWedge: .web(path: "/guides/homewalls/angle-wedge")
        }
    }
}
