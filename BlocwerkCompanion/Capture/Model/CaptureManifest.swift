import Foundation

/// `manifest.json` of a capture package, schema `blocwerk-scan/1` (capture design, section 2).
/// The video holds every frame; `frames.jsonl` describes each one.
struct CaptureManifest: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1
    static let schemaName = "blocwerk-scan/1"
    static let fileName = "manifest.json"
    static let framesFileName = "frames.jsonl"

    var schemaVersion = Self.currentSchemaVersion
    var schema = Self.schemaName
    var scanId: UUID
    /// The Blocwerk wall this scan is for, once the app knows it.
    var wallId: String?
    var startedAt: Date
    var appVersion: String
    var deviceModel: String
    var iosVersion: String
    /// True for a package made by the mock scan from a synthetic wall.
    var synthetic = false
    var conventions = CaptureConventions()
    /// False while recording, and for good if the app ended before the recording was closed.
    var complete = false
    /// Why the recording could not be completed, if it failed.
    var error: String?
    var wallBox: WallBoxRecord?
    var framesFile = Self.framesFileName
    var frameCount = 0
    var depthFrameCount = 0
    /// Frames ARKit delivered that are not in the video.
    var droppedFrameCount = 0
    var segments: [CaptureSegment] = []
    var mesh: MeshInfo?
    var coverage: CoverageRecord?
    /// Filled when the recording is closed.
    var files: [PackageFile] = []

    init(scanId: UUID, startedAt: Date, device: CaptureDevice) {
        self.scanId = scanId
        self.startedAt = startedAt
        appVersion = device.appVersion
        deviceModel = device.model
        iosVersion = device.systemVersion
    }

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
