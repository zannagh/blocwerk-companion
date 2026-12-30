import SwiftUI

extension EnvironmentValues {
    /// "Scan again" on a wall, for the upload sheets opened from there; nil elsewhere.
    @Entry var scanAgain: ScanAgain?
}

/// Which wall is scanned again, and since when: an older saved scan may be of another wall.
struct ScanAgain: Equatable, Sendable {
    let wallId: UUID
    let since: Date
}

/// Which wall the upload sheet starts with.
enum ScanUploadWall {
    /// What is chosen already, else the wall scanned again where the instance lists it and the scan was started for it.
    /// The picker stays.
    static func chosen(
        _ current: UUID?, scanningAgain: ScanAgain?, scanStartedAt: Date?, in walls: [WallSummary]
    ) -> UUID? {
        if let current {
            return current
        }
        guard let scanningAgain, let scanStartedAt, scanStartedAt >= scanningAgain.since else {
            return nil
        }
        return walls.first { $0.id == scanningAgain.wallId }?.id
    }
}
