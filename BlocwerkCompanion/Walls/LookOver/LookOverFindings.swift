import Foundation

/// `GET /api/walls/{w}/look-over/findings`: the state and the findings.
struct LookOverFindings: Decodable, Equatable, Sendable {
    let state: WallLookOver
    let findings: [LookOverFinding]
}
