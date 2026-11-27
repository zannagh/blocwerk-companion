import Foundation

/// The bottom bar's items, in order. The web app's other items (Walls, Home, Activity, Tools,
/// Profile) join as their screens arrive; until then they stay hidden.
enum AppTab: CaseIterable, Hashable {
    case walls
    case activity
    case capture
    case scans
    case settings

    static var visible: [AppTab] {
        allCases.filter(\.isAvailable)
    }

    var isAvailable: Bool {
        switch self {
        case .walls, .activity: false
        case .capture, .scans, .settings: true
        }
    }

    var title: String {
        switch self {
        case .walls: "Walls"
        case .activity: "Activity"
        case .capture: "Capture"
        case .scans: "Scans"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .walls: "square.grid.2x2"
        case .activity: "waveform.path.ecg"
        case .capture: "camera.viewfinder"
        case .scans: "square.stack.3d.up"
        case .settings: "gearshape"
        }
    }

    /// The first tab shown. Debug builds take `-bwInitialTab scans`, for headless screenshots.
    static var initial: AppTab {
        #if DEBUG
        let wanted = UserDefaults.standard.string(forKey: "bwInitialTab")
        if let tab = visible.first(where: { $0.title.lowercased() == wanted }) {
            return tab
        }
        #endif
        return .capture
    }
}
