import Foundation
import simd
import Testing
@testable import Blocwerk

/// A hold is cut off from the neighbours it touches. Made-up holds on a flat wall, in metres.
struct HoldScanSplitTests {
    private static let width = HoldScanShapes.width

    @Test func twoTouchingHoldsAreParted() throws {
        let mesh = HoldScanShapes.wall { x, y in
            max(HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05), HoldScanShapes.dome(x, y, at: [0.088, 0], radius: 0.05))
        }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(cut.isFree && cut.isSplit)
        #expect(cut.height == HoldCutter.heights[0])
        let right = try #require(cut.mesh.positions.map(\.x).max())
        #expect(abs(right - 0.044) < 0.004)
        #expect(abs(cut.mesh.size.y - 0.1) < 0.004)
        #expect(abs((cut.mesh.positions.map(\.z).max() ?? 0) - 0.05) < 0.001)
    }

    @Test func neighboursOnTwoSidesAreBothCutOff() throws {
        let mesh = HoldScanShapes.wall { x, y in
            [SIMD2<Float>(0, 0), [0.088, 0.01], [-0.02, -0.088]].map { HoldScanShapes.dome(x, y, at: $0, radius: 0.05) }.max()!
        }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(cut.isFree && cut.isSplit)
        #expect(cut.mesh.positions.allSatisfy { simd_length(SIMD2($0.x, $0.y)) < 0.053 })
    }

    /// The place where they touch is rounded by the computation, as in a real model.
    @Test func aRoundedCreaseIsStillFound() throws {
        let mesh = HoldScanShapes.wall { x, y in
            let (a, b) = (HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05), HoldScanShapes.dome(x, y, at: [0.088, 0], radius: 0.05))
            let near = max(0, 0.004 - abs(a - b)) / 0.004
            return max(a, b) + (min(a, b) > 0 ? near * near * 0.001 : 0)
        }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(cut.isFree && cut.isSplit)
        #expect(abs((cut.mesh.positions.map(\.x).max() ?? 0) - 0.044) < 0.005)
    }

    /// A long hold that is larger than the box has no crease: rather not free than cut in two.
    @Test func aHoldThatLeavesTheBoxIsNotCutThrough() throws {
        let mesh = HoldScanShapes.wall { x, y in max(0, 0.03 * 0.03 - y * y).squareRoot() * (1 + 0.2 * cos(x * 30)) }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(!cut.isFree && !cut.isSplit)
    }

    /// Its own groove from side to side is a crease too. A low ledge keeps the lowest cuts from freeing the hold, which
    /// is no reason to split it: a higher cut that is still usual frees it whole.
    @Test func aHoldWithAGrooveThatAHigherCutFreesStaysWhole() throws {
        let mesh = HoldScanShapes.wall { x, y in
            let hold = max(0, HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05) - max(0, 0.015 - abs(x - 0.02)))
            let ledge: Float = abs(y) < 0.01 && x < 0 ? 0.0065 : 0
            return max(hold, ledge)
        }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(cut.isFree && !cut.isSplit)
        #expect(cut.height == 0.008)
        #expect(abs(cut.mesh.size.x - 0.1) < 0.006)
    }

    /// The groove is as good a crease as the place where the neighbour touches: which one it is, is not clear. The
    /// result stays as without splitting.
    @Test func aGrooveDownToTheWallBesideANeighbourIsNotClear() throws {
        let cut = try #require(HoldCutter.cut(Self.grooved(bottom: 0.005), width: Self.width))

        #expect(!cut.isSplit)
        #expect(HoldCutText.warning(for: Self.result(of: cut)) != nil)
    }

    /// The neighbour goes, the hold is not cut through at its own groove.
    @Test func aHoldWithADeepGrooveKeepsBothHalves() throws {
        let cut = try #require(HoldCutter.cut(Self.grooved(bottom: 0.02), width: Self.width))

        #expect(cut.isSplit)
        let right = try #require(cut.mesh.positions.map(\.x).max())
        #expect(abs(right - 0.044) < 0.004)
    }

    private static func grooved(bottom: Float) -> HoldMesh {
        HoldScanShapes.wall { x, y in
            let hold = min(HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05), bottom + 1.5 * abs(x - 0.022))
            return max(hold, HoldScanShapes.dome(x, y, at: [0.088, 0], radius: 0.05))
        }
    }

    /// Three domes that run into each other to both sides: clear creases, but higher up than where two holds meet.
    @Test func aLongHoldWhoseCreasesStayHighIsNotSplit() throws {
        let mesh = HoldScanShapes.wall { x, y in
            [-0.078, 0, 0.078].map { HoldScanShapes.dome(x, y, at: [$0, 0], radius: 0.05) }.max()!
        }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(!cut.isSplit && !cut.isFree)
    }

    /// A hold next to a neighbour with a groove far from where they touch.
    @Test func aBoltHoleInTheNeighbourDoesNotMatter() throws {
        let mesh = HoldScanShapes.wall { x, y in
            let hold = max(HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05), HoldScanShapes.dome(x, y, at: [0.088, 0], radius: 0.05))
            return simd_length(SIMD2(x - 0.088, y)) < 0.006 ? 0.02 : hold
        }

        #expect(try #require(HoldCutter.cut(mesh, width: Self.width)).isSplit)
    }

    @Test func theRecordSaysThatItWasSplitAndOlderOnesAreStillRead() throws {
        var result = HoldScanResult(
            pictures: 34, size: [0.09, 0.06, 0.02], triangles: 1300, modelBytes: 1, cutHeight: 0.003, isFree: true)
        let old = try JSONEncoder().encode(result)
        result.isSplit = true
        let new = try JSONEncoder().encode(result)

        #expect(String(decoding: new, as: UTF8.self).contains("\"isSplit\":true"))
        #expect(try JSONDecoder().decode(HoldScanResult.self, from: new).isSplit == true)
        #expect(!String(decoding: old, as: UTF8.self).contains("isSplit"))
        #expect(try JSONDecoder().decode(HoldScanResult.self, from: old).isSplit == nil)
    }

    private static func result(of cut: HoldCut) -> HoldScanResult {
        HoldScanResult(
            pictures: 34, size: cut.mesh.size, triangles: cut.mesh.triangleCount, modelBytes: 1, cutHeight: cut.height,
            isFree: cut.isFree, isSplit: cut.isSplit ? true : nil)
    }

    /// A bolt hole in the hold is a ring of sharp bends; the cut must not go round it.
    @Test func aBoltHoleInTheMiddleIsNotTakenForTheHold() throws {
        let mesh = HoldScanShapes.wall { x, y in
            let hold = max(HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05), HoldScanShapes.dome(x, y, at: [0.088, 0], radius: 0.05))
            return simd_length(SIMD2(x, y)) < 0.008 ? 0.02 : hold
        }

        let cut = try #require(HoldCutter.cut(mesh, width: Self.width))

        #expect(cut.isFree && cut.isSplit)
        #expect(abs(cut.mesh.size.y - 0.1) < 0.004)
    }

    @Test func thePageAndTheNumbersSayThatANeighbourWasCutOff() {
        var result = HoldScanResult(
            pictures: 34, size: [0.09, 0.06, 0.02], triangles: 1300, modelBytes: 1, cutHeight: 0.003, isFree: true)
        #expect(!HoldTimesText.numbers(of: result).contains { $0.title == "Part along a crease" })

        result.isSplit = true

        #expect(HoldTimesText.numbers(of: result).contains { $0.title == "Part along a crease" && $0.value == "Cut off" })
        #expect(HoldCutText.warning(for: result)?.contains("cut along a crease") == true)
    }
}
