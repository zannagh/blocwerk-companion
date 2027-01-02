@testable import Blocwerk
import Foundation
import simd
import Testing

/// The back and the openings of a cut hold are closed, and what was measured stays. The models are made up.
struct HoldScanClosingTests {
    @Test func aDomeGetsAFlatBackOnTheWall() throws {
        let mesh = try HoldScanClosingShapes.dome()

        let closing = try #require(HoldClosing.closing(of: mesh))

        HoldScanClosingShapes.expectClosedBody(mesh, closing)
        let all = HoldScanClosingShapes.joined(mesh, closing)
        #expect(abs(all.positions.map(\.z).min()!) < 1e-6)
        // Nothing reaches further than the rim did, but for the way down to the wall.
        #expect(abs(all.size.x - mesh.size.x) < 1e-5)
        #expect(abs(all.size.y - mesh.size.y) < 1e-5)
        #expect(abs(all.size.z - mesh.size.z - HoldCutter.heights[0]) < 1e-4)
        let back = (0..<closing.triangleCount).filter { closing.corners(ofTriangle: $0).allSatisfy { $0.z == 0 } }
        #expect(!back.isEmpty)
        #expect(back.allSatisfy { closing.normals[Int(closing.indices[$0 * 3])] == [0, 0, -1] })
    }

    @Test func theVolumeIsThatOfTheBodyDownToTheWall() throws {
        let mesh = try HoldScanClosingShapes.dome()
        let closing = try #require(HoldClosing.closing(of: mesh))

        // Half a ball of 5 cm radius.
        let volume = HoldScanClosingShapes.volume(HoldScanClosingShapes.joined(mesh, closing))

        #expect(abs(volume - 2.0 / 3 * .pi * 0.05 * 0.05 * 0.05) < 0.00001)
    }

    @Test func aBoltHoleGetsAFloorAndTheBackStaysWhole() throws {
        let mesh = try HoldScanClosingShapes.boltHole()

        let closing = try #require(HoldClosing.closing(of: mesh))

        HoldScanClosingShapes.expectClosedBody(mesh, closing)
        let height = HoldCutter.heights[0]
        let floor = (0..<closing.triangleCount).filter {
            closing.corners(ofTriangle: $0).allSatisfy { abs($0.z - height) < 1e-5 }
        }
        #expect(!floor.isEmpty)
    }

    @Test func aRaggedRimIsBridgedWithoutBendingTheHold() throws {
        let mesh = HoldScanClosingShapes.raggedRim()

        let closing = try #require(HoldClosing.closing(of: mesh))

        HoldScanClosingShapes.expectClosedBody(mesh, closing)
        // Every point of the rim is still where it was, with the wall under it.
        #expect(Set(closing.positions.filter { $0.z > 0 }).isSubset(of: Set(mesh.positions)))
    }

    @Test func aTwoLobedHoldIsClosed() throws {
        let cut = try #require(HoldCutter.cut(HoldScanShapes.twoLobes(), width: HoldScanShapes.width))

        for mesh in [cut.mesh, cut.withNeighbour].compactMap(\.self) {
            HoldScanClosingShapes.expectClosedBody(mesh, try #require(HoldClosing.closing(of: mesh)))
        }
    }

    @Test func theOpeningOfASplitIsClosedDownToTheWall() throws {
        let cut = try #require(HoldCutter.cut(HoldScanShapes.twoDomes(), width: HoldScanShapes.width))
        #expect(cut.isSplit)

        let closing = try #require(HoldClosing.closing(of: cut.mesh))

        HoldScanClosingShapes.expectClosedBody(cut.mesh, closing)
        // The wall below the cut stays inside the outline of the hold.
        let reach = cut.mesh.positions.map(\.x).max()!
        #expect(closing.positions.allSatisfy { $0.x <= reach + 1e-5 })
    }

    /// The cut at 8 mm leaves rim points closer together than the mesh tells apart.
    @Test func aRimWithPointsAlmostInOnePlaceIsClosed() throws {
        let cut = try #require(HoldCutter.cut(HoldScanShapes.knobBesideALedge(), width: HoldScanShapes.width))

        HoldScanClosingShapes.expectClosedBody(cut.mesh, try #require(HoldClosing.closing(of: cut.mesh)))
    }

    @Test func aRimHighAboveTheWallGetsNoLidInTheAir() throws {
        var mesh = try HoldScanClosingShapes.dome()
        mesh.positions = mesh.positions.map { $0 + [0, 0, 0.02] }

        #expect(HoldClosing.closing(of: mesh) == nil)
    }

    @Test func aBackThatWouldCutThroughTheHoldIsNotAdded() throws {
        // A small closed piece that stands through the wall plane, where the flat back would be.
        var spike = HoldScanClosingShapes.tetrahedron()
        spike.positions = spike.positions.map { $0 * 0.1 + [0, 0, -0.002] }
        let mesh = HoldScanClosingShapes.joined(try HoldScanClosingShapes.dome(), spike)

        #expect(HoldClosing.closing(of: mesh) == nil)
    }

    /// Some hundred shapes with ragged rims, narrow bays, openings and overhangs.
    @Test func whateverIsAddedCutsThroughNothing() {
        var closed = 0
        for number in 0..<200 {
            let mesh = HoldScanRandomShapes.shape(number)
            guard mesh.triangleCount > 0, let closing = HoldClosing.closing(of: mesh) else {
                continue
            }
            closed += 1
            HoldScanClosingShapes.expectClosedBody(mesh, closing)
            #expect(!HoldScanRandomShapes.passesThrough(closing, mesh), "shape \(number)")
        }

        // Most of them close, or the check above says little.
        #expect(closed > 120)
    }

    @Test func aClosedBodyNeedsNothing() throws {
        let closing = try #require(HoldClosing.closing(of: HoldScanClosingShapes.tetrahedron()))

        #expect(closing.triangleCount == 0)
    }

    @Test func whatCannotBeClosedSoundlyIsNotTouched() {
        #expect(HoldClosing.closing(of: HoldMesh()) == nil)
        var broken = HoldScanClosingShapes.tetrahedron()
        broken.positions[0].x = .nan
        #expect(HoldClosing.closing(of: broken) == nil)
        #expect(HoldClosing.closing(of: HoldScanClosingShapes.fin()) == nil)
    }
}
