import Foundation

/// The bottom bar's items, in the order of the web app's phone bar. The web's Home and Session
/// items depend on server state and are left out until they have something to show.
enum AppTab: CaseIterable, Hashable {
    case walls
    case activity
    case tools
    case profile

    var title: String {
        switch self {
        case .walls: "Walls"
        case .activity: "Activity"
        case .tools: "Tools"
        case .profile: "Profile"
        }
    }

    var symbol: String {
        switch self {
        case .walls: "square.grid.2x2"
        case .activity: "waveform.path.ecg"
        case .tools: "book"
        case .profile: "person"
        }
    }

    /// The same page on the web app.
    var webPath: String {
        switch self {
        case .walls: "/walls"
        case .activity: "/activity"
        case .tools: "/tools"
        case .profile: "/profile"
        }
    }
}
