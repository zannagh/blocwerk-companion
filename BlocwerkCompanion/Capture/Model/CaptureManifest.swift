import Foundation

/// `manifest.json` of a capture package, schema `blocwerk-scan/1` as the server defines it
/// (`docs/scan-package.md` in the Blocwerk repository). ARKit conventions, unconverted; times
/// are seconds since the recording started (`ARFrame.timestamp` less the start's).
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
    /// The wall's main direction: a point on it and its normal, out of the wall.
    var referencePlane: ReferencePlane?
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
    /// How the package was recorded and what its raw streams hold. Phone side only: the server
    /// ignores it.
    var capture: CaptureSettings?
    /// The files in `raw/`, hashed when the recording closed. Kept out of `files`, which the
    /// server checks against the file kinds it takes.
    var rawFiles: [PackageFile]?
    /// Set when an interrupted recording was finalised later. Phone side only: the server
    /// ignores it.
    var recovery: RecoveryInfo?
    /// Photos of panels added to the scan before its upload (`photos/` files, listed in `files`).
    var panelPhotos: [ManifestPanelPhoto]?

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
