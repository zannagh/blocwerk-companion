@testable import Blocwerk
import Foundation
import Testing

/// Apple's pictures of a wall are of no use without the places they were taken from.
struct HoldScanPosesTests {
    @Test func picturesWithoutCameraPlacesAreRefusedBeforeComputing() async throws {
        let folder = HoldScanFolder(url: .temporaryDirectory.appending(path: "HoldScanPosesTests-\(UUID().uuidString)"))
        defer { try? FileManager.default.removeItem(at: folder.url) }
        try FileManager.default.createDirectory(at: folder.pictures, withIntermediateDirectories: true)
        for number in 1...HoldReconstruction.fewestPictures {
            try Data([1]).write(to: folder.pictures.appending(path: "\(number).heic"))
        }
        let record = HoldScanRecord(
            id: UUID(), name: "Hold 1", way: .wallArea, createdAt: .now, device: "iPhone18,1", system: "26.1")
        let reconstruction = HoldReconstruction(
            folder: folder, record: record, uncut: folder.uncut, model: folder.model)

        await #expect(throws: HoldScanError.noPoses) {
            _ = try await reconstruction.run { _, _ in }
        }
    }
}
