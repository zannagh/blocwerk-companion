import Foundation

/// `manifest.json` of a capture package. This is a PROTOTYPE (schema version 0). Field names
/// follow the planned `blocwerk-scan/1` format, but it is incomplete (no wall box or mesh) and
/// can change without migration.
struct CaptureManifest: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 0
    static let schemaName = "blocwerk-scan/0-prototype"
    static let fileName = "manifest.json"
    static let framesFileName = "frames.jsonl"

    var schemaVersion = Self.currentSchemaVersion
    var schema = Self.schemaName
    var prototype = true
    var scanId: UUID
    var startedAt: Date
    var appVersion: String
    var deviceModel: String
    var iosVersion: String
    var conventions = CaptureConventions()
    /// False while recording, and for good if the app ended before the recording was closed.
    var complete = false
    /// Why the recording could not be completed, if it failed.
    var error: String?
    var video: VideoInfo?
    var cameraLock: CameraLockInfo?
    var framesFile = Self.framesFileName
    var frameCount = 0
    var depthFrameCount = 0
    /// Frames ARKit delivered that are not in the video.
    var droppedFrameCount = 0
    var segments: [CaptureSegment] = []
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
