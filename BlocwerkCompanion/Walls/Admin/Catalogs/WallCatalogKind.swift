import Foundation

/// The two lists of a wall's own that its admins keep, with the website's words for each.
enum WallCatalogKind: CaseIterable, Sendable {
    case styles, holdTypes

    /// The longest name the instance takes.
    static let nameLimit = 24

    var path: String {
        self == .styles ? "boulder-styles" : "hold-types"
    }

    var title: String {
        self == .styles ? "Boulder styles" : "Hold types"
    }

    var explanation: String {
        switch self {
        case .styles:
            "Add styles of your own for this wall. They sit next to the built-in ones when somebody tags or browses "
                + "boulders. A hidden style is no longer offered; boulders that have it keep it."
        case .holdTypes:
            "Add hold types of your own for this wall. They sit next to the built-in grips and hooks when somebody tags "
                + "or browses boulders. A hidden type is no longer offered; boulders that have it keep it."
        }
    }

    var placeholder: String {
        self == .styles ? "e.g. Slab" : "e.g. Undercling"
    }

    var newNameLabel: String {
        self == .styles ? "New style name" : "New hold type name"
    }

    var addTitle: String {
        self == .styles ? "Add style" : "Add hold type"
    }

    var failure: String {
        "The \(self == .styles ? "styles" : "hold types") could not be changed. Try again."
    }
}
