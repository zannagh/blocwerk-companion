import Foundation
import Testing
@testable import Blocwerk

/// Writing the two models of a split hold.
struct HoldScanShapeFilesTests {
    private static let earlier = Data("earlier".utf8)

    @Test(arguments: [true, false])
    func aFailedWriteLeavesBothShapesAsTheyWere(isWholeFailing: Bool) throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let nowhere = folder.appending(path: "missing/shape.usdz")
        let model = isWholeFailing ? folder.appending(path: "hold.usdz") : nowhere
        let whole = isWholeFailing ? nowhere : folder.appending(path: "whole.usdz")
        let kept = isWholeFailing ? model : whole
        try Self.earlier.write(to: kept)
        let cut = try #require(HoldCutter.cut(HoldScanShapes.twoDomes(), width: HoldScanShapes.width))

        #expect(throws: (any Error).self) {
            try HoldShapeFiles(model: model, wholeModel: whole).write(cut, as: HoldModelFile(mesh: cut.mesh))
        }

        #expect(try Data(contentsOf: kept) == Self.earlier)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).count == 1)
    }

    @Test func bothShapesReplaceEarlierOnesAndAnUnsplitHoldKeepsOne() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let files = HoldShapeFiles(
            model: folder.appending(path: "hold.usdz"), wholeModel: folder.appending(path: "whole.usdz"))
        var cut = try #require(HoldCutter.cut(HoldScanShapes.twoDomes(), width: HoldScanShapes.width))
        try Self.earlier.write(to: files.model)

        let other = try files.write(cut, as: HoldModelFile(mesh: cut.mesh))

        // Both shapes are closed, so each has more triangles than were measured.
        #expect(other.shape.closed == true && other.other?.closed == true)
        #expect(other.shape.triangles > cut.mesh.triangleCount)
        #expect((other.other?.triangles ?? 0) > cut.withNeighbour?.triangleCount ?? 0)
        for url in [files.model, try #require(files.wholeModel)] {
            let read = try HoldModelFile.read(url)
            HoldScanClosingShapes.expectClosedBody(read.mesh, try #require(read.closing))
        }
        #expect(try Data(contentsOf: files.model) != Self.earlier)
        cut.withNeighbour = nil
        #expect(try files.write(cut, as: HoldModelFile(mesh: cut.mesh)).other == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["hold.usdz"])
    }
}
