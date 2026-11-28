import Foundation

/// The wall page's pages on a phone, in the web carousel's order. It opens on the overview.
enum WallPage: String, CaseIterable, Identifiable, Sendable {
    case activity
    case members
    case overview
    case boulders
    case details

    var id: Self { self }

    var title: String {
        switch self {
        case .activity: "Activity"
        case .members: "Members"
        case .overview: "Overview"
        case .boulders: "Boulders"
        case .details: "Wall details"
        }
    }

    /// The web page's `?view=` for the pages that stay on the web for now.
    var webView: String? {
        switch self {
        case .activity: "settings"
        case .members: "members"
        case .details: "details"
        case .overview, .boulders: nil
        }
    }
}
