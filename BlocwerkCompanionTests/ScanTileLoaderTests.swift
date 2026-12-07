import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct ScanTileLoaderTests {
    /// A 2 x 2 PNG: 16 bytes decoded.
    private nonisolated static let png = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2), format: {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return format
    }()).pngData { $0.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }

    private func tile(_ sha: String) -> ScanTile {
        ScanTile(level: 1, sha: sha, rect: .zero)
    }

    @Test func decodedTilesStayUnderTheCapWhileAPlanNeverCompletes() async {
        // "slow" never arrives, so the plan never completes and nothing is dropped by settling.
        let loader = ScanTileLoader(capBytes: 32) { sha in
            if sha == "slow" {
                try? await Task.sleep(for: .seconds(60))
                return nil
            }
            return Self.png
        }
        for sha in ["a", "b", "c"] {
            loader.want([tile(sha), tile("slow")])
            await loader.idle([sha])
        }
        #expect(Set(loader.images.keys) == ["b", "c"])
        loader.clear()
        #expect(loader.images.isEmpty)
    }

    @Test func tilesStillDrawnAreNeverDropped() async {
        let loader = ScanTileLoader(capBytes: 16) { sha in
            if sha == "slow" {
                try? await Task.sleep(for: .seconds(60))
                return nil
            }
            return Self.png
        }
        loader.want([tile("a")])
        await loader.idle(["a"])
        // The new plan never completes, so "a" stays drawn under it; over the cap, it must not be dropped.
        loader.want([tile("b"), tile("slow")])
        await loader.idle(["b"])
        #expect(Set(loader.images.keys) == ["a", "b"])
        #expect(Set(loader.drawn.map(\.sha)) == ["a", "b"])
        loader.clear()
    }

    @Test func aFailedTileIsTriedAgainWhileTheViewSitsStill() async throws {
        let calls = Counter()
        let loader = ScanTileLoader(retryAfter: 0.05) { _ in
            await calls.next() == 1 ? nil : Self.png
        }
        loader.want([tile("x")])
        await loader.idle(["x"])
        for _ in 0..<40 where loader.images["x"] == nil {
            try await Task.sleep(for: .milliseconds(25))
        }
        #expect(await calls.count == 2)
        #expect(loader.images["x"] != nil)
    }

    @Test func aFailedTileIsTriedAgainLater() async {
        let calls = Counter()
        var clock = Date(timeIntervalSince1970: 0)
        let loader = ScanTileLoader(retryAfter: 15, now: { clock }) { _ in
            await calls.next() == 1 ? nil : Self.png
        }
        loader.want([tile("x")])
        await loader.idle(["x"])
        loader.want([tile("x")])
        await loader.idle(["x"])
        #expect(await calls.count == 1)
        clock += 16
        loader.want([tile("x")])
        await loader.idle(["x"])
        #expect(await calls.count == 2)
        #expect(loader.images["x"] != nil)
    }

    @Test func aTileTheNewPlanDropsStopsLoading() async {
        let loader = ScanTileLoader { _ in
            try? await Task.sleep(for: .seconds(60))
            return Task.isCancelled ? nil : Self.png
        }
        loader.want([tile("a")])
        loader.want([tile("b")])
        loader.clear()
        #expect(loader.images.isEmpty && loader.drawn.isEmpty)
    }
}

private actor Counter {
    private(set) var count = 0

    func next() -> Int {
        count += 1
        return count
    }
}
