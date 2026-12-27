import Foundation

/// The bottom bar's items, in the order of the web app's phone bar (`TabBarState.items` says which show).
enum AppTab: CaseIterable, Hashable {
    /// Takes Home's place in the bar while a climbing session is live.
    case session
    /// A past session open for logging; the red dot.
    case logging
    /// "Browse" in the bar.
    case walls
    case activity
    case tools
    case profile

    var title: String {
        switch self {
        case .session: "Session"
        case .logging: "Logging"
        case .walls: "Browse"
        case .activity: "Activity"
        case .tools: "Tools"
        case .profile: "Profile"
        }
    }

    var symbol: String {
        switch self {
        case .session, .logging: "circle.fill"
        case .walls: "square.grid.2x2"
        case .activity: "waveform.path.ecg"
        case .tools: "book"
        case .profile: "person"
        }
    }

    /// The same page on the web app.
    var webPath: String {
        switch self {
        case .session, .logging: "/activity"
        case .walls: "/walls"
        case .activity: "/activity"
        case .tools: "/tools"
        case .profile: "/profile"
        }
    }
}
