import Foundation
import simd
import Testing
@testable import Blocwerk

/// When a hold is split at all, what is kept of it, and that a hold which was fine never gets worse.
struct HoldScanSplitScopeTests {
    private static let width = HoldScanShapes.width

    /// The cut at 8 mm frees it whole, so nothing is split off it.
    @Test func aLoneHoldKeepsItsBase() throws {
        let cut = try #require(HoldCutter.cut(HoldScanShapes.knobBesideALedge(), width: Self.width))

        #expect(cut.isFree && !cut.isSplit)
        #expect(cut.height == 0.008)
        #expect(cut.withNeighbour == nil)
        #expect(HoldCutText.warning(for: Self.result(of: cut))?.contains("crease") != true)
    }

    /// Geometry cannot tell its second dome from a neighbour, so the shape with it is kept too.
    @Test func whatWasCutOffIsKeptToBePutBack() throws {
        let cut = try #require(HoldCutter.cut(HoldScanShapes.twoLobes(), width: Self.width))

        #expect(cut.isSplit)
        #expect((cut.mesh.positions.map(\.x).max() ?? 0) < 0.05)
        let whole = try #require(cut.withNeighbour)
        #expect((whole.positions.map(\.x).max() ?? 0) > 0.095)
        let warning = try #require(HoldCutText.warning(for: Self.result(of: cut)))
        #expect(warning.contains("put back") && !warning.contains("neighbour,"))
    }

    /// A scrap that hangs on the neighbour by one point belongs to neither once the neighbour is gone.
    @Test func aScrapJoinedByAPointIsNotKept() throws {
        var mesh = HoldScanShapes.twoDomes()
        let top = try #require(mesh.positions.firstIndex { simd_distance($0, [0.088, 0, 0.05]) < 0.001 })
        let next = UInt32(mesh.positions.count)
        mesh.positions += [[0.095, 0.004, 0.06], [0.095, -0.004, 0.06]]
        mesh.normals += [[0, 0, 1], [0, 0, 1]]
        mesh.textureCoordinates += [[0, 0], [0, 0]]
        mesh.indices += [UInt32(top), next, next + 1]

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(cut.isSplit)
        #expect((cut.mesh.positions.map(\.x).max() ?? 0) < 0.05)
    }

    /// A part of the hold that ends just short of the side: what is left after the split is still not free.
    @Test func aSplitShapeThatReachesTheSideIsNotFree() throws {
        let mesh = HoldScanShapes.wall { x, y in
            let tail: Float = abs(y) < 0.007 && x < 0 && x > -0.099 ? 0.03 : 0
            return max(
                HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05),
                HoldScanShapes.dome(x, y, at: [0.088, 0], radius: 0.05), tail)
        }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(!cut.isFree && !cut.isSplit)
    }

    @Test func aModelWithTooManyTrianglesIsLeftAsItWas() throws {
        let mesh = HoldScanShapes.twoDomes()

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width, mostSplit: 1_000))

        #expect(!cut.isSplit && cut.withNeighbour == nil)
        #expect(cut.height == HoldCutter.heights.last)
    }

    @Test func aStoppedComputationDoesNotSplit() async throws {
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return HoldCutter.cut(HoldScanShapes.twoDomes(), width: HoldScanShapes.width)
        }

        #expect(try #require(await task.value).isSplit == false)
    }

    @Test func brokenModelsDoNotEndTheApp() {
        #expect(HoldCutter.cut(HoldMesh(), width: Self.width) == nil)
        _ = HoldCutter.cut(Self.mesh([[0, 0, 0.02], [0.01, 0, 0.02], [0, 0.01, 0.02]], [0, 1, 2]), width: Self.width)
        var broken = HoldScanShapes.twoDomes()
        broken.positions[5050] = [.nan, .nan, .nan]
        broken.positions[5051] = [.infinity, 0, 0.02]
        _ = HoldCutter.cut(broken, width: Self.width)
        // Three triangles on one edge.
        let fan = Self.mesh(
            [[0, 0, 0.02], [0.01, 0, 0.02], [0, 0.01, 0.02], [0, -0.01, 0.02], [0, 0, 0.03]],
            [0, 1, 2, 1, 0, 3, 0, 1, 4])
        _ = HoldCutter.cut(fan, width: Self.width)
        _ = HoldSplitter.split(fan, width: Self.width)
        _ = HoldSplitter.split(broken, width: Self.width)
    }

    @Test(arguments: [Float.nan, .infinity])
    func aBrokenPointInTheMiddleIsLeftOut(value: Float) throws {
        var broken = HoldScanShapes.twoDomes()
        broken.positions[50 * 101 + 50] = [value, value, value]

        let cut = try #require(HoldCutter.cut(broken, width: Self.width))

        #expect(cut.mesh.positions.allSatisfy { $0.x.isFinite && $0.y.isFinite && $0.z.isFinite })
        #expect(cut.isSplit)
    }

    private static func mesh(_ positions: [SIMD3<Float>], _ indices: [UInt32]) -> HoldMesh {
        HoldMesh(
            positions: positions, normals: positions.map { _ in [0, 0, 1] },
            textureCoordinates: positions.map { _ in .zero }, indices: indices)
    }

    private static func result(of cut: HoldCut) -> HoldScanResult {
        HoldScanResult(
            pictures: 34, size: cut.mesh.size, triangles: cut.mesh.triangleCount, modelBytes: 1, cutHeight: cut.height,
            isFree: cut.isFree, isSplit: cut.isSplit ? true : nil,
            other: cut.withNeighbour.map { HoldModelNumbers(size: $0.size, triangles: $0.triangleCount, modelBytes: 1) })
    }
}
