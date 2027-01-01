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

        #expect(other?.triangles == cut.withNeighbour?.triangleCount)
        #expect(try Data(contentsOf: files.model) != Self.earlier)
        cut.withNeighbour = nil
        #expect(try files.write(cut, as: HoldModelFile(mesh: cut.mesh)) == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["hold.usdz"])
    }
}
