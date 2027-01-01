import Foundation
import Testing
@testable import Blocwerk

/// What a scan remembers of its link, when the server or the app moves on meanwhile.
@MainActor
struct ScanLinkStateTests {
    private let scan: ScanLinkScan

    init() throws {
        scan = try ScanLinkScan()
    }

    @Test func aWallThatCanNoLongerBeReadDoesNotCountAsUnlinked() async throws {
        await scan.link(FakeShapeServer.product)
        let mine = try #require(scan.linked)
        scan.server.isWallGone.withLock { $0 = true }
        await #expect(throws: APIError.status(404)) {
            try await ScanLinkRemoval.remove(mine, source: .instance(scan.client))
        }
    }

    @Test func linkingToTheProductTheOldOneBecameKeepsTheNewShape() async {
        await scan.link(FakeShapeServer.other)
        scan.server.isMerged.withLock { $0 = true }
        await scan.link(FakeShapeServer.product)
        #expect(scan.server.shapes.withLock { $0[FakeShapeServer.member] } != nil)
        #expect(scan.linked?.productId == UUID(uuidString: FakeShapeServer.product))
    }

    @Test func aLinkMadeWhileTheModelIsComputedStays() async throws {
        let computing = HoldScanLibrary(store: scan.library.store, freeSpace: { nil }) { [scan] _, _ in
            scan.computing?.relink(to: ScanLinkScan.sampleLink, of: scan.id)
            throw HoldScanError.emptyModel
        }
        scan.computing = computing
        computing.compute([scan.id])
        while computing.isComputing {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(computing.item(scan.id)?.record.link == ScanLinkScan.sampleLink)
    }

    @Test func theNoticeSaysWhoWillSeeTheShape() {
        #expect(ScanLinkText.warning(wall: "The Attic") == "Everyone who can see The Attic will see this 3D shape. "
            + "An administrator can share it with all walls. Bits of the wall may show on it.")
    }
}
