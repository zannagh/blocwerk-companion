import Foundation

/// What a boulder lets a hold be used for.
enum HoldUsage: String, CaseIterable, Codable, Sendable {
    case handAndFoot = "HandAndFoot"
    case handOnly = "HandOnly"
    case footOnly = "FootOnly"
}
