import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

/// What the editor's sharp picture holds on to and asks for: left, turned, zoomed out, and on a cropped photo.
@MainActor
struct HoldSharpPictureLifeTests {
    /// Counts the asks for a tile; every one fails, or waits until it is cancelled.
    private final class Asked: Sendable {
        private let state = Mutex((asks: 0, cancelled: 0))

        var asks: Int { state.withLock { $0.asks } }
        var cancelled: Int { state.withLock { $0.cancelled } }

        func source(_ panel: ScanViewPanel, waits: Bool = false) -> HoldSharpSource {
            HoldSharpSource(panel: panel) { _ in
                self.state.withLock { $0.asks += 1 }
                if waits, (try? await Task.sleep(for: .seconds(30))) == nil {
                    self.state.withLock { $0.cancelled += 1 }
                }
                return nil
            }
        }
    }

    private static func panel(crop: [Double]? = nil) -> ScanViewPanel {
        ScanViewPanel(
            panelId: UUID(), photoSha: "p", width: 1536, height: 1536, tile: 1536, fade: [1.5, 3],
            levels: ["1": ["0_0": "one"]], crop: crop)
    }

    private static func opened(_ view: CGSize = CGSize(width: 400, height: 800)) -> StageViewport {
        StageViewport.opening(photo: CGSize(width: 1000, height: 1000), view: view)
    }

    private static func near(_ viewport: StageViewport) -> StageViewport {
        var near = viewport
        near.zoom(to: StageViewport.maxZoom, about: CGPoint(x: viewport.view.width / 2, y: viewport.view.height / 2))
        return near
    }

    private func wait(_ seconds: Double = 0.3) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    @Test func aSessionWithAScanIsFreed() async {
        let scan = Self.panel()
        let panel = WallPanel(id: scan.panelId, col: 0, row: 0, sha: "p", isOutdated: false)
        let document = ScanViewDocument(wallId: UUID(), panels: [scan], mesh: nil)
        weak var freed: HoldEditorSession?
        do {
            let session = await HoldSuggestedSupport.session([HoldSuggestedSupport.hold(0)])
            HoldSharpPictureModifier.take(
                document, into: session, wallId: document.wallId, panel: panel, source: nil, reload: ScanViewReload())
            #expect(session.sharpPicture != nil)
            freed = session
        }
        await wait()
        #expect(freed == nil)
    }

    @Test func leftItAsksNoMoreAndItsLoaderIsFreed() async {
        let asked = Asked()
        weak var loader: ScanTileLoader?
        do {
            let sharp = HoldSharpPicture(retryAfter: 0.05)
            sharp.show(asked.source(Self.panel()))
            sharp.follow(Self.near(Self.opened()))
            await wait()
            #expect(asked.asks > 1, "a failed tile is tried again while it shows")
            loader = sharp.loader
            sharp.leave()
            await wait(0.1)
            let then = asked.asks
            sharp.follow(Self.near(Self.opened()))
            await wait()
            #expect(asked.asks == then)
            sharp.comeBack()
            await wait()
            #expect(asked.asks > then)
            sharp.leave()
        }
        await wait()
        #expect(loader == nil)
    }

    @Test func turningThePhoneShowsNoScanWithoutAZoom() {
        let sharp = HoldSharpPicture()
        sharp.show(HoldSharpSource(panel: Self.panel()) { _ in nil })
        var viewport = Self.opened()
        sharp.follow(viewport)
        viewport.resize(to: CGSize(width: 800, height: 400))
        sharp.follow(viewport)
        #expect(sharp.view.alpha == 0)
        viewport.resize(to: CGSize(width: 400, height: 800))
        sharp.follow(viewport)
        #expect(sharp.view.alpha == 0)
    }

    @Test func zoomingOutCancelsWhatIsStillLoading() async {
        let asked = Asked()
        let sharp = HoldSharpPicture()
        sharp.show(asked.source(Self.panel(), waits: true))
        sharp.follow(Self.near(Self.opened()))
        await wait(0.1)
        #expect(asked.asks == 1 && asked.cancelled == 0)
        sharp.follow(Self.opened())
        await wait(0.1)
        #expect(asked.cancelled == 1)
    }

    @Test func onACroppedPhotoATileLiesWhereTheCropPutsIt() {
        let tiles = HoldSharpTiles(frame: CGRect(x: 0, y: 0, width: 400, height: 400))
        let tile = ScanTile(level: 2, sha: "s", rect: CGRect(x: 768, y: 768, width: 768, height: 768))
        tiles.show([tile], images: [:], plan: ScanTilePlan(panel: Self.panel(crop: [0.25, 0.25, 0.5, 0.5])))
        #expect(tiles.subviews.map(\.frame) == [CGRect(x: 200, y: 200, width: 400, height: 400)])
    }
}
