#if DEBUG
import Foundation
import simd

/// Runs the coverage and guidance logic over a recorded package offline: its final mesh, the
/// frames that have depth (about what the phone looked at, five times a second), their poses
/// and depth maps. For tests and for calibrating thresholds against a real recording.
struct ScanReplay {
    var package: URL
    /// Replaces the recorded exposure time, to see what a different shutter would have done.
    var exposureOverride: Double?
    /// Every n-th depth frame only; 1 replays all.
    var stride = 1
    /// Seconds into the replay at which the climber taps Skip, one stage each.
    var skips: [TimeInterval] = []

    func run(session: CoverageSession = CoverageSession()) throws -> ReplayResult {
        var session = session
        session.setMesh(try mesh())
        session.isCounting = true
        var result = ReplayResult()
        var start: TimeInterval?
        var pending = skips.sorted()
        try forEachFrame { frame in
            let begin = start ?? frame.timestamp
            start = begin
            while let next = pending.first, frame.timestamp - begin >= next {
                session.skipStage()
                pending.removeFirst()
            }
            result.note(session.observe(frame), at: frame.timestamp)
        }
        result.finish(session)
        return result
    }

    /// The package's final mesh.
    func mesh() throws -> MeshSnapshot {
        let manifest = try ReplayManifest.load(from: package)
        let file = manifest.mesh?.file ?? "mesh/arkit.ply"
        return try PLYReader.mesh(from: Data(contentsOf: package.appending(path: file)))
    }

    /// Each frame with depth and normal tracking, in recording order, one at a time (the depth
    /// maps of a long recording do not fit in memory together).
    func forEachFrame(_ body: (CoverageFrame) throws -> Void) throws {
        let manifest = try ReplayManifest.load(from: package)
        let frames = Dictionary(manifest.frames.map { ($0.t, $0) }, uniquingKeysWith: { first, _ in first })
        let width = manifest.video?.width ?? 3840
        let height = manifest.video?.height ?? 2160
        for (index, entry) in manifest.depth.enumerated() where index % stride == 0 {
            guard let frame = frames[entry.t], frame.tracking == "normal" else {
                continue
            }
            try body(makeFrame(frame, entry: entry, width: width, height: height))
        }
    }

    private func makeFrame(
        _ frame: ReplayManifest.Frame, entry: DepthEntry, width: Int, height: Int
    ) -> CoverageFrame {
        let intrinsics = CameraIntrinsics(
            fx: frame.intrinsics.fx, fy: frame.intrinsics.fy, cx: frame.intrinsics.cx, cy: frame.intrinsics.cy,
            width: width, height: height)
        let visibility = DepthPNGReader.visibility(
            depth: package.appending(path: entry.file), confidence: package.appending(path: entry.confidenceFile),
            imageWidth: width, imageHeight: height)
        return CoverageFrame(
            camera: CoverageCamera(transform: Self.matrix(frame.pose), intrinsics: intrinsics),
            timestamp: frame.t, depth: visibility,
            exposureDuration: exposureOverride ?? frame.camera?.exposureDurationSeconds ?? 1.0 / 60,
            ambientIntensity: nil)
    }

    static func matrix(_ values: [Float]) -> simd_float4x4 {
        guard values.count == 16 else {
            return matrix_identity_float4x4
        }
        return simd_float4x4(columns: (
            SIMD4(values[0], values[1], values[2], values[3]), SIMD4(values[4], values[5], values[6], values[7]),
            SIMD4(values[8], values[9], values[10], values[11]), SIMD4(values[12], values[13], values[14], values[15])))
    }
}
#endif
