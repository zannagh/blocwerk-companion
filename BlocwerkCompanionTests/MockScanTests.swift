import Foundation
import Testing
import simd
@testable import Blocwerk

struct MockScanTests {
    private let wall = SyntheticWall.home()

    @Test func thePathIsTheSameEveryTime() {
        let first = MockCameraPath.standard()
        let second = MockCameraPath.standard()

        #expect(first.frameCount == second.frameCount && first.frameCount > 600)
        for index in stride(from: 0, to: first.frameCount, by: 97) {
            let time = first.time(ofFrame: index)
            #expect(first.pose(at: time) == second.pose(at: time))
        }
    }

    @Test func posesAreRigidAndUpright() {
        let path = MockCameraPath.standard()
        for index in stride(from: 0, to: path.frameCount, by: 50) {
            let pose = path.pose(at: path.time(ofFrame: index))
            let rotation = simd_float3x3(
                SIMD3(pose.columns.0.x, pose.columns.0.y, pose.columns.0.z),
                SIMD3(pose.columns.1.x, pose.columns.1.y, pose.columns.1.z),
                SIMD3(pose.columns.2.x, pose.columns.2.y, pose.columns.2.z))
            #expect(abs(rotation.determinant - 1) < 1e-4)
            #expect(abs(pose.columns.0.y) < 1e-4)
            #expect(pose.columns.3.w == 1)
        }
    }

    @Test func theWallHasAnOverhangAndHolds() throws {
        let downward = wall.triangles.filter { $0.triangle.normal.y < -0.4 }

        #expect(downward.reduce(0) { $0 + $1.triangle.area } > 2.5)
        #expect(wall.triangles.count > 100)
        let hit = try #require(wall.raycast(Ray(origin: [-1, 1.5, 0], direction: [0, 0, -1])))
        #expect(abs(hit.z + 2) < 0.06)
    }

    @Test func rendersDepthOfTheGeometry() {
        let camera = CoverageCamera(
            transform: CameraPose.lookAt(from: [-1, 1.5, 0], to: [-1, 1.5, -2]),
            intrinsics: MockFrameRenderer.intrinsics)

        let image = SoftwareRasterizer(triangles: wall.triangles).render(
            camera: camera, width: 256, height: 192, shaded: false)

        let centre = image.depth[96 * 256 + 128]
        #expect(abs(centre - 2) < 0.06)
        #expect(image.depth.filter { $0 > 0 }.count > 256 * 150)
    }

    @Test func theScriptedPathTurnsTheWallGreen() {
        let path = MockCameraPath.standard(framesPerSecond: 5)
        var session = CoverageSession(greenMillimetresPerPixel: MockScanController.greenMillimetresPerPixel)
        var reveal = MockMeshReveal(scene: wall)
        reveal.reveal(from: CoverageCamera(transform: wall.overview, intrinsics: MockFrameRenderer.intrinsics), visibility: AlwaysVisible())
        for index in stride(from: 0, to: path.frameCount, by: 5) {
            let camera = CoverageCamera(transform: path.pose(at: path.time(ofFrame: index)), intrinsics: MockFrameRenderer.intrinsics)
            reveal.reveal(from: camera, visibility: AlwaysVisible())
        }
        session.setMesh(reveal.mesh)
        session.isCounting = true
        var last = session.update(hints: [])
        for index in 0..<path.frameCount {
            let time = path.time(ofFrame: index)
            last = session.observe(CoverageFrame(
                camera: CoverageCamera(transform: path.pose(at: time), intrinsics: MockFrameRenderer.intrinsics),
                timestamp: time, depth: nil, exposureDuration: MockFrameRenderer.exposureDuration))
        }

        #expect(last.display.summary.greenFraction > 0.9)
    }

    @Test func theMeshAppearsAsTheCameraSeesIt() {
        var reveal = MockMeshReveal(scene: wall)
        let left = CoverageCamera(
            transform: CameraPose.lookAt(from: [-1.5, 1.5, -0.5], to: [-1.5, 1.5, -2]),
            intrinsics: MockFrameRenderer.intrinsics)

        let before = reveal.mesh.faceCount
        let first = reveal.reveal(from: left, visibility: AlwaysVisible())
        let afterLeft = reveal.revealedCount
        let again = reveal.reveal(from: left, visibility: AlwaysVisible())
        reveal.reveal(from: CoverageCamera(transform: wall.overview, intrinsics: MockFrameRenderer.intrinsics), visibility: AlwaysVisible())

        #expect(before == 0 && first && !again)
        #expect(afterLeft > 100 && reveal.revealedCount > afterLeft)
    }

    @Test func writesASyntheticPackage() async throws {
        let root = Fixtures.temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        var manifest = Fixtures.manifest()
        manifest.synthetic = true
        let recorder = CaptureRecorder(
            root: root, manifest: manifest, firstSegment: SegmentPlan(cameraLock: MockFrameRenderer.cameraLock),
            framesPerSecond: 10, origin: MockFrameRenderer.clockStart)
        let renderer = MockFrameRenderer(scene: wall)
        let path = MockCameraPath.standard()
        for index in 0..<6 {
            let time = path.time(ofFrame: index)
            let frame = try #require(await renderer.render(pose: path.pose(at: time), time: time, withDepth: index % 2 == 0))
            try await recorder.record(frame.sample)
            try await Task.sleep(for: .milliseconds(100))
        }

        var reveal = MockMeshReveal(scene: wall)
        reveal.reveal(from: CoverageCamera(transform: wall.overview, intrinsics: MockFrameRenderer.intrinsics), visibility: AlwaysVisible())
        _ = try await recorder.finish(mesh: reveal.mesh)

        let data = try Data(contentsOf: recorder.directory.appending(path: CaptureManifest.fileName))
        let written = try CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
        #expect(written.isComplete && written.synthetic == true && written.mesh != nil)
        #expect(written.video == VideoFormat(width: 1280, height: 720, fps: 10))
        #expect(written.frames.first?.t == 0)
        #expect(written.frames.count + (await recorder.stats.droppedFrameCount) == 6)
        #expect(written.depth.first?.width == 256)
        #expect(written.segments.first?.exposureLock?.focusLocked == true)
    }
}
