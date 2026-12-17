import Foundation

/// Why a person reports something (`reason` of `POST /api/v1/reports`). The instance's own `Blocked` reason, filed when
/// someone blocks a person, is never offered here: the instance refuses it from a person.
enum ReportReason: String, CaseIterable, Identifiable, Sendable {
    case offensive = "Offensive"
    case sexual = "Sexual"
    case violence = "Violence"
    case spam = "Spam"
    case privateData = "PrivateData"
    case other = "Other"

    var id: String { rawValue }

    /// What the report sheet lists.
    var label: String {
        switch self {
        case .offensive: "Offensive or harassment"
        case .sexual: "Sexual content"
        case .violence: "Violence or a threat"
        case .spam: "Spam"
        case .privateData: "Someone's private data"
        case .other: "Something else"
        }
    }
}
