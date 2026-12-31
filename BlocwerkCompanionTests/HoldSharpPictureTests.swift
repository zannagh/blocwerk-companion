import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The editor's sharp picture of a scanned wall, and the words that name volumes.
@MainActor
struct HoldSharpPictureTests {
    private let panel = ScanViewPanel(
        panelId: UUID(), photoSha: "p", width: 1536, height: 1536, tile: 1536, fade: [1.5, 3],
        levels: ["1": ["0_0": "one"]], crop: nil)

    /// The website's cases: where the photo opens zoomed in, the fade counts from there, and ends by the largest zoom.
    @Test(arguments: [(2.2, 2.2, 0.0), (3.3, 2.2, 0), (6.6, 2.2, 1), (6, 6, 0), (12, 6, 1)])
    func theFadeCountsFromTheOpeningZoom(zoom: Double, base: Double, expected: Double) {
        #expect(abs(ScanTilePlan(panel: panel).strength(atZoom: zoom, openedAt: base, most: 12) - expected) < 1e-9)
    }

    @Test func thePhotoOpensPlainTurnsSharpZoomedInAndGoesBack() {
        let sharp = HoldSharpPicture()
        sharp.show(HoldSharpSource(panel: panel) { _ in nil })
        let opened = StageViewport.opening(photo: CGSize(width: 1000, height: 1000), view: CGSize(width: 400, height: 800))
        sharp.follow(opened)
        #expect(sharp.view.alpha == 0 && sharp.view.frame == opened.frame)
        var near = opened
        near.zoom(to: StageViewport.maxZoom, about: CGPoint(x: 200, y: 400))
        sharp.follow(near)
        #expect(sharp.view.alpha == 1 && sharp.pickedView.alpha == 1)
        #expect(sharp.pickedView.frame == CGRect(origin: .zero, size: near.size))
        sharp.follow(opened)
        #expect(sharp.view.alpha == 0)
        sharp.show(nil)
        #expect(sharp.loader == nil && sharp.view.subviews.isEmpty)
    }

    @Test func twoPlacesWithTheSameTileAreBothDrawn() {
        let tiles = [0, 768].map { ScanTile(level: 2, sha: "same", rect: CGRect(x: $0, y: 0, width: 768, height: 768)) }
        let drawn = HoldSharpTiles(frame: CGRect(x: 0, y: 0, width: 400, height: 400))
        drawn.show(tiles, images: [:], plan: ScanTilePlan(panel: panel))
        #expect(drawn.subviews.map(\.frame.minX) == [0, 200])
    }

    @Test func onlyThePartInSightIsAskedFor() {
        var viewport = StageViewport(photo: CGSize(width: 1000, height: 1000), view: CGSize(width: 400, height: 800))
        #expect(HoldSharpPicture.visible(viewport) == CGRect(x: 0, y: 0, width: 1, height: 1))
        viewport.zoom(to: 4, about: CGPoint(x: 200, y: 400))
        #expect(HoldSharpPicture.visible(viewport) == CGRect(x: 0.375, y: 0.25, width: 0.25, height: 0.5))
    }

    @Test func switchedOffItStaysOffForTheNextVisit() throws {
        let name = "HoldSharpPictureTests"
        let store = try #require(UserDefaults(suiteName: name))
        store.removePersistentDomain(forName: name)
        #expect(HoldLayers(kept: store).sharp)
        var layers = HoldLayers(kept: store)
        layers.sharp = false
        layers.keep(in: store)
        #expect(!HoldLayers(kept: store).sharp)
        store.removePersistentDomain(forName: name)
    }

    @Test func volumesAreNamedBesideTheHoldsAndNotCountedAsHolds() {
        let box = CGRect(x: 0.2, y: 0.2, width: 0.1, height: 0.1)
        let holds = [RecognitionHold(id: 0, box: box), RecognitionHold(id: 1, box: box, isVolume: true)]
        var show = RecognitionShow()
        show.isStill = true
        for piece in [RecognitionPiece.holds(holds), .found(1), .finished] {
            show.take(piece, now: 0)
        }
        #expect(RecognitionWords(show, now: 0).title == "1 hold and 1 volume found")
        #expect(RecognitionWords.announcement(after: .finished, show) == "Done. 1 hold and 1 volume to look over.")
    }
}
