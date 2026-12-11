import Foundation

/// Where a training photo comes from, as the web's "Where is the photo from?" offers it.
enum TrainingSource: String, Codable, CaseIterable, Hashable, Sendable {
    case notStated = "NotStated"
    case ownPhoto = "OwnPhoto"
    case permission = "Permission"
    case openLicence = "OpenLicence"
    case other = "Other"

    var title: String {
        switch self {
        case .notStated: "Choose…"
        case .ownPhoto: "I took this photo"
        case .permission: "I have permission"
        case .openLicence: "Open licence"
        case .other: "Other"
        }
    }

    /// Permission and Other ask for a sentence.
    var asksDetail: Bool {
        self == .permission || self == .other
    }

    var detailLabel: String {
        self == .permission ? "Who gave permission" : "Why you may share it"
    }
}
