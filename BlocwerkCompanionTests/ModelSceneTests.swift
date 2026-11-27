import Testing
import simd
@testable import Blocwerk

/// The wall-model scene without the private model files: a made-up facet and texture.
struct ModelSceneTests {
    /// 1 m × 1 m, red, with surface only in its left half.
    private func texture() -> ModelTexture {
        let side = 20
        let mask = (0..<(side * side)).map { UInt8($0 % side < side / 2 ? 255 : 0) }
        return ModelTexture(
            width: side, height: side, pixels: Array(repeating: 0xFFFF_0000, count: side * side),
            mask: mask, aRange: 0...1, bRange: 0...1)
    }

    /// A vertical facet at z = -2 facing the climber.
    private let facet = ModelFacet(id: "0", origin: [-0.5, 0.5, -2], u: [1, 0, 0], v: [0, 1, 0], normal: [0, 0, 1])

    @Test func convertsModelAxesToARKit() {
        #expect(ModelPlacement.position([1000, 2000, 3000]) == [1, 3, -2])
        #expect(ModelPlacement.direction([0, -1, 0]) == [0, 0, 1])
    }

    @Test func keepsOnlyCellsWhereTheMaskHasSurface() {
        let cells = ModelCells.triangles(facet: facet, texture: texture(), index: 0)

        #expect(cells.count == 2 * 5 * 10)
        #expect(cells.allSatisfy { ($0.triangle.a.x + $0.triangle.b.x + $0.triangle.c.x) / 3 < 0.01 })
        #expect(cells.allSatisfy { simd_distance($0.triangle.normal, [0, 0, 1]) < 1e-4 && $0.texture?.index == 0 })
    }

    @Test func drawsTheTextureIntoTheVideo() {
        let cells = ModelCells.triangles(facet: facet, texture: texture(), index: 0)
        let camera = CoverageCamera(
            transform: CameraPose.lookAt(from: [-0.25, 1, -1], to: [-0.25, 1, -2]),
            intrinsics: MockFrameRenderer.intrinsics)

        let image = SoftwareRasterizer(triangles: cells, textures: [texture()]).render(
            camera: camera, width: 128, height: 72, shaded: true)

        #expect(image.pixels[36 * 128 + 64] == 0xFFFF_0000)
        #expect(abs(image.depth[36 * 128 + 64] - 1) < 0.01)
    }

    @Test func plansAPathAPersonCanHold() {
        let cells = ModelCells.triangles(facet: facet, texture: texture(), index: 0)

        let path = FacetPathPlanner.path(for: [facet], textures: [texture()], scene: cells)

        #expect(path.duration > 10)
        for index in stride(from: 0, to: path.frameCount, by: 7) {
            let eye = path.pose(at: path.time(ofFrame: index)).columns.3
            #expect(FacetPathPlanner.phoneHeights.contains(eye.y) || index == 0)
            #expect(eye.z > -2)
        }
    }

    @Test func anUprightPhoneRecordsTheSensorLyingSideways() {
        let upright = CameraPose.lookAt(from: [0, 1.5, 0], to: [0, 1.5, -2])

        let sensor = MockCameraPath.sensorPose(upright)

        #expect(simd_distance(SIMD3(sensor.columns.0.x, sensor.columns.0.y, sensor.columns.0.z), [0, -1, 0]) < 1e-5)
        #expect(simd_distance(SIMD3(sensor.columns.1.x, sensor.columns.1.y, sensor.columns.1.z), [1, 0, 0]) < 1e-5)
        #expect(sensor.columns.3 == upright.columns.3)
    }
}
