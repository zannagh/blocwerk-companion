#if DEBUG
import Foundation

/// The parts of a package's manifest the offline replay reads: the frames with their poses,
/// the depth maps and the video size.
struct ReplayManifest: Decodable, Sendable {
    struct Frame: Decodable, Sendable {
        var t: TimeInterval
        var pose: [Float]
        var intrinsics: Intrinsics
        var tracking: String
        var camera: Camera?
    }

    struct Intrinsics: Decodable, Sendable {
        var fx: Float
        var fy: Float
        var cx: Float
        var cy: Float
    }

    struct Camera: Decodable, Sendable {
        var exposureDurationSeconds: Double
        var iso: Float
    }

    struct Video: Decodable, Sendable {
        var width: Int
        var height: Int
    }

    var frames: [Frame]
    var depth: [DepthEntry]
    var video: Video?
    var mesh: MeshFile?

    static func load(from package: URL) throws -> ReplayManifest {
        let data = try Data(contentsOf: package.appending(path: "manifest.json"))
        return try JSONDecoder().decode(ReplayManifest.self, from: data)
    }
}
#endif
