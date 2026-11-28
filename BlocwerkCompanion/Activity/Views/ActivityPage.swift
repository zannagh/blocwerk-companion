import Foundation

/// The Activity page's two pages, as the web's carousel: the overview and the list of all activities.
enum ActivityPage: String, CaseIterable, Identifiable {
    case overview
    case list

    var id: Self { self }

    var title: String {
        switch self {
        case .overview: "Activity"
        case .list: "All activities"
        }
    }
}
