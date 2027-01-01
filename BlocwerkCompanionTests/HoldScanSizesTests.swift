@testable import Blocwerk
import Foundation
import Testing

/// The two sizes of a scan: the model that stays, and the rest, which only serves another computation.
struct HoldScanSizesTests {
    private let support = HoldScanPicturesSupport()

    @Test func theTwoSizesAreWhatTheScanTakes() throws {
        defer { support.remove() }
        let scan = try support.scan()
        // Twelve pictures with depth, the checkpoint and the uncut model; the rest is both shapes and the record.
        #expect(scan.pictureBytes == 12 * 1500 + 5000 + 4000)
        #expect(scan.bytes - scan.pictureBytes > 5000)
        #expect(scan.bytes - scan.pictureBytes < 7000)
    }

    @Test func bothAreNamed() throws {
        defer { support.remove() }
        var item = try support.scan()
        (item.bytes, item.pictureBytes) = (206_000_000, 200_000_000)
        #expect(HoldSizesText.text(for: item) == "Model \(text(6_000_000)), pictures \(text(200_000_000))")
    }

    @Test func withoutAModelOnlyThePictures() throws {
        defer { support.remove() }
        var item = try support.scan(computed: false)
        (item.bytes, item.pictureBytes) = (206_000_000, 200_000_000)
        #expect(HoldSizesText.text(for: item) == "Pictures \(text(206_000_000))")
    }

    @Test func withoutPicturesOnlyTheModel() throws {
        defer { support.remove() }
        var item = try support.scan()
        (item.bytes, item.pictureBytes) = (6_000_000, 0)
        #expect(HoldSizesText.text(for: item) == "Model \(text(6_000_000))")
    }

    private func text(_ bytes: Int64) -> String {
        bytes.formatted(.byteCount(style: .file))
    }
}
