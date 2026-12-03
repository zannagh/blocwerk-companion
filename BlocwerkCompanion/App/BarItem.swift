import Foundation

/// One item of the bottom bar: a tab, or a shortcut that opens a wall on the Walls tab (Home).
enum BarItem: Hashable, Identifiable {
    case tab(AppTab)
    /// The home wall's overview, shown when a home wall is set.
    case home(wallId: UUID)

    var id: String {
        switch self {
        case .tab(let tab): "tab-\(tab.title)"
        case .home: "home"
        }
    }

    var title: String {
        switch self {
        case .tab(let tab): tab.title
        case .home: "Home"
        }
    }

    var isLive: Bool {
        self == .tab(.session)
    }

    var symbol: String {
        switch self {
        case .tab(let tab): tab.symbol
        case .home: "house"
        }
    }
}
