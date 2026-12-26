import Foundation
import Testing
@testable import Blocwerk

/// Which scan pictures belong to a panel photo, for the panel viewer and the setter's photo.
struct ScanViewPanelTests {
    private let id = UUID()

    private func shown(_ sha: String?, id: UUID?) -> WallPanel {
        WallPanel(id: id, col: 0, row: 0, sha: sha, isOutdated: false)
    }

    private func document(photo: String, crop: [Double]? = nil) -> ScanViewDocument {
        let panel = ScanViewPanel(
            panelId: id, photoSha: photo, width: 4032, height: 3024, tile: 1536, fade: [1.5, 3], levels: [:], crop: crop)
        return ScanViewDocument(wallId: UUID(), panels: [panel], mesh: nil)
    }

    @Test func theyAreOfThePhotoThatShows() {
        #expect(document(photo: "a").panel(for: shown("a", id: id)) != nil)
        // The photo was replaced after the scan's pictures were made.
        #expect(document(photo: "a").panel(for: shown("b", id: id)) == nil)
        #expect(document(photo: "a").panel(for: shown("a", id: UUID())) == nil)
        #expect(document(photo: "a").panel(for: shown("a", id: nil)) == nil)
    }

    @Test func aCroppedPhotoTakesThoseOfItsOriginal() {
        #expect(document(photo: "original", crop: [0, 0, 0.5, 1]).panel(for: shown("cropped", id: id)) != nil)
    }
}
