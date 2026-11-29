import Testing
import simd
@testable import Blocwerk

struct WallModelTests {
    private func area(_ model: WallModel, _ surfels: [SurfelKey: Surfel], where test: (Surfel) -> Bool) -> Float {
        model.counted.compactMap { surfels[$0] }.filter(test).reduce(0) { $0 + $1.area }
    }

    @Test func keepsTheWallTheOverhangAndTheSideWall() {
        let (model, surfels) = RoomFixture.model()
        let kinds = model.areaByKind

        #expect(abs((kinds[.wall] ?? 0) - 8) < 0.6)
        #expect(abs((kinds[.overhang] ?? 0) - 6.5) < 0.6)
        #expect(abs((kinds[.leftSideWall] ?? 0) - 6.8) < 0.6)
        #expect(kinds[.rightSideWall] == nil)
        #expect(area(model, surfels) { $0.centre.z > 2 } == 0)
    }

    @Test func dropsTheFloorTheCeilingAndTheBag() {
        let (model, surfels) = RoomFixture.model()

        #expect(abs((model.floor ?? 0) - RoomFixture.floor) < 0.05)
        #expect(area(model, surfels) { $0.normal.y > 0.9 } == 0)
        #expect(area(model, surfels) { $0.centre.y > 2.5 } == 0)
        #expect(area(model, surfels) { $0.centre.z > 0.3 && $0.centre.z < 0.7 } == 0)
    }

    @Test func aHoldOnTheWallBelongsToIt() throws {
        let (model, _) = RoomFixture.model()
        let hold = SurfelKey([0.5, -0.1, -1.9])

        let segment = try #require(model.segment(of: hold))

        #expect(segment.kind == .wall)
    }

    @Test func withoutAReferenceEveryUprightSurfaceCounts() {
        var map = SurfelMap()
        map.setMesh(RoomFixture.mesh())
        let model = WallModelBuilder.build(map.surfels, reference: nil, lowestCamera: nil)

        #expect(area(model, map.surfels) { $0.centre.z > 2 } > 5)
        #expect(model.areaByKind[.leftSideWall] == nil)
    }

    @Test func aSideWallOnTheRightIsNamedSo() {
        var map = SurfelMap()
        var mesh = MeshSnapshot()
        let corners: [SIMD3<Float>] = [[2, -1, -2], [2, -1, 0], [2, 1, 0], [2, 1, -2]]
        for triangle in [
            SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
            SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
        ] {
            for piece in triangle.split(spacing: 0.08) {
                mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [0])
            }
        }
        map.setMesh(mesh)

        let model = WallModelBuilder.build(map.surfels, reference: RoomFixture.reference, lowestCamera: nil)

        #expect(model.segments.map(\.kind) == [.rightSideWall])
    }

    @Test func theMapCountsOnlyTheWallAndColoursItBeforeRecording() {
        var session = CoverageSession()
        session.setMesh(RoomFixture.mesh())
        session.setReference(at: [0, -0.5, -2])
        let overlay = session.update(hints: [], includeOverlay: true).overlay ?? []

        #expect(session.map.counted == session.map.wall.counted)
        #expect(abs(session.map.summary.totalArea - 21.3) < 1.5)
        #expect(Set(overlay.flatMap(\.groups).map(\.tone)) == [.wall])
    }
}
