import Foundation

/// Body of `PUT /api/v1/me/activities/{id}/time`.
struct HealthTimeBody: Encodable, Sendable {
    let revision: Int
    let start: String
    let end: String
    let effort: Int?

    init(_ update: HealthTimeUpdate) {
        revision = update.revision
        start = update.start.formatted(.iso8601)
        end = update.end.formatted(.iso8601)
        effort = update.effort
    }
}
