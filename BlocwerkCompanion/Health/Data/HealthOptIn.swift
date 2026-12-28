import Foundation

/// `GET` and `PUT /api/v1/me/health`: whether the account keeps Apple Health times on the instance, and since when.
struct HealthOptIn: Codable, Hashable, Sendable {
    let enabled: Bool
    var since: Date? = nil
    /// Since when its ratings count in the effort statistics; nil while they do not.
    var ratingsCountSince: Date? = nil
}
