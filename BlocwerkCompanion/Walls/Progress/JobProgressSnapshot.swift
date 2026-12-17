import Foundation

/// `GET /api/v1/walls/{w}/progress`: the running jobs first, then those that ended within the last hour.
struct JobProgressSnapshot: Decodable, Equatable, Sendable {
    let jobs: [JobProgressItem]
}
