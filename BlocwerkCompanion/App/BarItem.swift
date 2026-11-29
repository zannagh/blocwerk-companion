import Foundation

/// One item of the bottom bar: a tab, or a shortcut that opens a wall on the Walls tab (Home, Session).
enum BarItem: Hashable, Identifiable {
    case tab(AppTab)
    /// The home wall's overview, shown when a home wall is set.
    case home(wallId: UUID)
    /// The live session's wall, on its boulder list, shown while a session runs.
    case session(wallId: UUID)

    var id: String {
        switch self {
        case .tab(let tab): "tab-\(tab.title)"
        case .home: "home"
        case .session: "session"
        }
    }

    var title: String {
        switch self {
        case .tab(let tab): tab.title
        case .home: "Home"
        case .session: "Session"
        }
    }

    var isLive: Bool {
        if case .session = self {
            return true
        }
        return false
    }

    var symbol: String {
        switch self {
        case .tab(let tab): tab.symbol
        case .home: "house"
        case .session: "circle.fill"
        }
    }
}
