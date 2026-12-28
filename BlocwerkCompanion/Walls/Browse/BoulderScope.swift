import Foundation

/// Which boulders the list shows, as the browser chose it (the web's `?style=`, `?hold=`, `?mine=`).
enum BoulderScope: Hashable, Sendable {
    case all
    case style(BoulderStyleOption)
    case holdType(BoulderStyleOption)
    case projects
    case favorites

    var label: String {
        switch self {
        case .all: "All boulders"
        case .style(let option), .holdType(let option): option.label
        case .projects: "My projects"
        case .favorites: "Favourites"
        }
    }

    /// The web's icon, an asset of `BrowseIcons`.
    var icon: String {
        switch self {
        case .all: "browse-all"
        case .style(let option), .holdType(let option): option.icon
        case .projects: "browse-projects"
        case .favorites: "browse-favorites"
        }
    }

    /// Whether a family stays in the list: it shows under every style and hold type a member has, and on an own list
    /// when any member is on it.
    func matches(_ members: [UUID], facets: BoulderFacets?, mine: MineMarks) -> Bool {
        switch self {
        case .all: true
        case .style(let option): (facets?.styles ?? 0) & option.flag != 0
        case .holdType(let option): (facets?.holdTypes ?? 0) & option.flag != 0
        case .projects: members.contains(where: mine.isProject)
        case .favorites: members.contains(where: mine.isFavourite)
        }
    }
}
