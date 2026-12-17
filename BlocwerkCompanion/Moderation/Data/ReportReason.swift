import Foundation

/// Why a person reports something (`reason` of `POST /api/v1/reports`). `blocked` is the instance's own, filed when
/// someone blocks a person: it can show in a queue but is never offered (`pickable`), as the instance refuses it.
enum ReportReason: String, CaseIterable, Identifiable, Sendable {
    case offensive = "Offensive"
    case sexual = "Sexual"
    case violence = "Violence"
    case spam = "Spam"
    case privateData = "PrivateData"
    case other = "Other"
    case blocked = "Blocked"

    var id: String { rawValue }

    /// The reasons the report sheet offers.
    static var pickable: [ReportReason] {
        allCases.filter { $0 != .blocked }
    }

    /// What the report sheet lists.
    var label: String {
        switch self {
        case .offensive: "Offensive or harassment"
        case .sexual: "Sexual content"
        case .violence: "Violence or a threat"
        case .spam: "Spam"
        case .privateData: "Someone's private data"
        case .other: "Something else"
        case .blocked: "Blocked by someone (filed for the operator)"
        }
    }
}
