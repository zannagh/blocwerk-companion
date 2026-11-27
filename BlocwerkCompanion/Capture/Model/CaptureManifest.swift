import Foundation

/// `manifest.json` of a capture package, schema `blocwerk-scan/1` as the server defines it
/// (`docs/scan-package.md` in the Blocwerk repository). ARKit conventions, unconverted; times
/// are seconds on the session clock (`ARFrame.timestamp`).
struct CaptureManifest: Codable, Equatable, Sendable {
    static let schemaName = "blocwerk-scan/1"
    static let fileName = "manifest.json"

    var schemaVersion = Self.schemaName
    var scanId: UUID
    /// The wall the scan is uploaded to; not known while capturing.
    var wallId: UUID?
    var startedAt: Date
    var app: AppVersion
    var device: DeviceInfo
    /// Set with the first frame.
    var video: VideoFormat?
    /// Set with the first frame, when the camera could be configured.
    var exposureLock: ExposureLock?
    /// The two floor ends and the top above the first, in ARKit world.
    var wallBox: [[Float]]?
    var wallBoxReach: WallBoxReach?
    /// True for a package from the mock scan.
    var synthetic: Bool?
    var coverage: CoverageReport?
    var segments: [CaptureSegment] = []
    /// Every video frame, in recording order.
    var frames: [FrameEntry] = []
    var depth: [DepthEntry] = []
    var mesh: MeshFile?
    /// Filled when the recording is closed without errors; empty means incomplete.
    var files: [PackageFile] = []

    init(scanId: UUID, startedAt: Date, device: CaptureDevice) {
        self.scanId = scanId
        self.startedAt = startedAt
        app = AppVersion(version: device.appVersion, build: device.appBuild)
        self.device = DeviceInfo(model: device.model, osVersion: device.osVersion)
    }

    /// A package is complete once its files are listed.
    var isComplete: Bool {
        !files.isEmpty
    }

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
