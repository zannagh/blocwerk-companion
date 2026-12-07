import Foundation

/// Where the boulder browser is: the landing cards, a card page, or a list narrowed to one card.
enum BoulderBrowse: Hashable, Sendable {
    case landing
    case holdTypes
    case styles
    case list(BoulderScope)

    /// The level one step up (the back bar), or nil on the landing.
    var up: BoulderBrowse? {
        switch self {
        case .landing: nil
        case .holdTypes, .styles: .landing
        case .list(.style): .styles
        case .list(.holdType): .holdTypes
        case .list: .landing
        }
    }

    var title: String {
        switch self {
        case .landing: "Boulders"
        case .holdTypes: "By Hold Type"
        case .styles: "By Style"
        case .list(let scope): scope.label
        }
    }

    /// The web's icon for the level, shown in the bar.
    var icon: String {
        switch self {
        case .landing: BoulderScope.all.icon
        case .holdTypes: "browse-holdtypes"
        case .styles: "browse-styles"
        case .list(let scope): scope.icon
        }
    }
}
