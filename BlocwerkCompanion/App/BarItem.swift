import Foundation

/// One item of the bottom bar: a tab, or Home, which opens the home wall on the Walls tab or asks for one.
enum BarItem: Hashable, Identifiable {
    case tab(AppTab)
    case home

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

    var isLogging: Bool {
        self == .tab(.logging)
    }

    /// A breathing dot instead of a symbol: green for the live session, red for the one being logged.
    var isDot: Bool {
        isLive || isLogging
    }

    var symbol: String {
        switch self {
        case .tab(let tab): tab.symbol
        case .home: "house"
        }
    }

    /// Exactly one item of `items` is highlighted: Home while it opened the Walls tab and is in the bar, else the tab's.
    func isSelected(tab selection: AppTab, openedByHome: Bool, in items: [BarItem]) -> Bool {
        let isHome = selection == .walls && openedByHome && items.contains(.home)
        switch self {
        case .home: return isHome
        case .tab(let tab): return tab == selection && !isHome
        }
    }
}
