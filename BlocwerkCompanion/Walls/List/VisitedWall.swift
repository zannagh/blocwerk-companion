import Foundation

/// A public wall as the Walls tab reads it for a visitor: the reader, marks and live updates of the public browser.
@MainActor
final class VisitedWall {
    let source: any WallDataSource
    let live = WallLiveCenter()
    let queue = MarkQueue(writer: UnsentMarkWriter(), file: nil)

    init(source: any WallDataSource) {
        self.source = source
    }

    convenience init(wallId: UUID) {
        self.init(source: DebugLaunch.sampleVisitorSource(wallId) ?? PublicWallDataSource(wallId: wallId))
    }

    /// A public wall is never kept for offline use.
    func forget() {
        (source as? PublicWallDataSource)?.clearCache()
    }
}
