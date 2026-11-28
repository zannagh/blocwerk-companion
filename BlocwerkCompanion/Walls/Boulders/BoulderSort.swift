import Foundation

/// The boulder list's orders, as the web app's wall view offers them.
enum BoulderSort: String, CaseIterable, Identifiable, Sendable {
    case newest
    case oldest
    case gradeAscending
    case gradeDescending
    case rating
    case myAttempts

    var id: Self { self }

    var title: String {
        switch self {
        case .newest: "Newest"
        case .oldest: "Oldest"
        case .gradeAscending: "Grade ↑ (easy first)"
        case .gradeDescending: "Grade ↓ (hard first)"
        case .rating: "Rating"
        case .myAttempts: "Most attempts by me"
        }
    }
}
