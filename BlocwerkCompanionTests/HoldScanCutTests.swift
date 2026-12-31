@testable import Blocwerk
import Foundation
import simd
import Testing

/// The hold is freed from the wall and its neighbours. The models are made up: domes on a flat wall.
struct HoldScanCutTests {
    @Test func theCutLeavesOnlyTheHoldInTheMiddle() throws {
        let mesh = Self.wall { x, y in
            max(Self.dome(x, y, at: [0, 0], radius: 0.05), Self.dome(x, y, at: [0.11, 0.02], radius: 0.03))
        }

        let cut = try #require(HoldCutter.cut(mesh, width: 0.3))

        #expect(cut.isFree)
        #expect(cut.height == HoldCutter.heights[0])
        #expect(abs(cut.mesh.size.x - 0.1) < 0.004)
        #expect(abs(cut.mesh.size.y - 0.1) < 0.004)
        #expect(cut.mesh.positions.allSatisfy { $0.z >= 0.00299 })
        #expect(cut.mesh.positions.contains { abs($0.z - 0.003) < 1e-5 })
    }

    @Test func aRoughWallIsCutHigher() throws {
        // A 4 mm high ledge from side to side joins the hold to the edge of the box.
        let mesh = Self.wall { x, y in max(Self.dome(x, y, at: [0, 0], radius: 0.05), abs(y) < 0.01 ? 0.004 : 0) }

        let cut = try #require(HoldCutter.cut(mesh, width: 0.3))

        #expect(cut.isFree)
        #expect(cut.height == 0.005)
    }

    @Test func aShapeThatReachesTheSideIsSaidToBeNotFree() throws {
        let mesh = Self.wall { x, y in max(Self.dome(x, y, at: [0, 0], radius: 0.05), abs(y) < 0.01 ? 0.03 : 0) }

        #expect(try #require(HoldCutter.cut(mesh, width: 0.3)).isFree == false)
    }

    @Test func aBareWallGivesNoHold() {
        #expect(HoldCutter.cut(Self.wall { _, _ in 0 }, width: 0.3) == nil)
    }

    @Test func theModelIsBroughtIntoMetresAndTheHoldsOwnAxes() throws {
        let plane = HoldPlane(point: [1, 1.2, -2], normal: simd_normalize([0.6, 0.1, 0.8]))
        let box = HoldBox(plane: plane, around: plane.point, width: 0.3)
        let fit = SimilarityFit(
            scale: 2.5, rotation: simd_quatf(angle: 1.1, axis: simd_normalize([1, 2, 3])), translation: [3, 0, 1])
        var mesh = Self.wall { x, y in Self.dome(x, y, at: [0, 0], radius: 0.05) }
        mesh.positions = mesh.positions.map {
            let world = box.frame * SIMD4($0, 1)
            return fit.apply([world.x, world.y, world.z])
        }

        let own = HoldPlacement(fit: fit, box: box, placedPictures: 0).inOwnAxes(mesh)
        let cut = try #require(HoldCutter.cut(own, width: box.width))

        #expect(abs(cut.mesh.size.x - 0.1) < 0.004)
        #expect(abs(cut.mesh.positions.map(\.z).max()! - 0.05) < 0.001)
    }

    @Test func aCutModelComesBackFromItsFile() throws {
        let mesh = Self.wall { x, y in Self.dome(x, y, at: [0, 0], radius: 0.05) }
        let cut = try #require(HoldCutter.cut(mesh, width: 0.3)).mesh
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString + ".usdz")
        defer { try? FileManager.default.removeItem(at: file) }

        try HoldModelFile(mesh: cut).write(to: file)
        let read = try HoldModelFile.read(file).mesh

        #expect(read.triangleCount == cut.triangleCount)
        #expect(simd_distance(read.size, cut.size) < 1e-4)
    }

    @Test func filesInAModelStartAtMultiplesOf64() {
        let entries = [
            StoredZip.Entry(name: "hold.usda", data: Data("one".utf8)),
            StoredZip.Entry(name: "textures/a.png", data: Data(repeating: 7, count: 100)),
        ]
        let zip = StoredZip.write(entries)

        #expect(StoredZip.read(zip) == entries)
        #expect(zip.firstRange(of: Data("one".utf8))?.lowerBound == 64)
        #expect((zip.firstRange(of: Data(repeating: 7, count: 100))?.lowerBound ?? 1) % 64 == 0)
    }

    private static func dome(_ x: Float, _ y: Float, at middle: SIMD2<Float>, radius: Float) -> Float {
        max(0, radius * radius - simd_length_squared(SIMD2(x, y) - middle)).squareRoot()
    }

    /// A 30 x 30 cm piece of wall, as heights in steps of 2 mm.
    private static func wall(_ height: (Float, Float) -> Float) -> HoldMesh {
        let steps = 150
        var mesh = HoldMesh()
        for row in 0...steps {
            for column in 0...steps {
                let x = Float(column) * 0.002 - 0.15
                let y = Float(row) * 0.002 - 0.15
                mesh.positions.append([x, y, height(x, y)])
                mesh.normals.append([0, 0, 1])
                mesh.textureCoordinates.append([x, y])
            }
        }
        for row in 0..<steps {
            for column in 0..<steps {
                let corner = UInt32(row * (steps + 1) + column)
                let above = corner + UInt32(steps + 1)
                mesh.indices += [corner, corner + 1, above, corner + 1, above + 1, above]
            }
        }
        return mesh
    }
}
