import Foundation

/// `PATCH /api/v1/me/progression`: the window (7 to 365 days) and the grouping the account keeps; a field left out
/// stays as it is.
struct ProgressionSettingsRequest: Encodable, Equatable, Sendable {
    var windowDays: Int?
    var groupBy: String?
}
