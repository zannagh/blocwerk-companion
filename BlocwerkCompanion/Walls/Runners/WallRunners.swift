import Foundation

/// The wall's "3D runners" card (`GET /api/v1/walls/{w}/runners`).
struct WallRunners: Decodable, Equatable, Sendable {
    /// False when runners are off on the instance.
    let enabled: Bool
    /// False when this session may not revoke, share or approve runners.
    let canChangeRunners: Bool
    /// The runners that can serve the wall: its own, and other admins' shared ones.
    let runners: [RunnerInfo]
    /// The wall's GPU jobs that wait, run, or are delivered and not installed yet.
    let jobs: [RunnerJob]
}
