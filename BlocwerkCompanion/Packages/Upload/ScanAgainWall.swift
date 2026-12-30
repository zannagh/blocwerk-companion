import SwiftUI

extension EnvironmentValues {
    /// The wall "Scan again" was tapped on, for the upload sheets opened from there; nil elsewhere.
    @Entry var scanAgainWallId: UUID?
}

/// Which wall the upload sheet starts with.
enum ScanUploadWall {
    /// What is chosen already, else the wall scanned again where the instance lists it. The picker stays.
    static func chosen(_ current: UUID?, scanningAgain: UUID?, in walls: [WallSummary]) -> UUID? {
        current ?? walls.first { $0.id == scanningAgain }?.id
    }
}
