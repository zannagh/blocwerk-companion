import Foundation
import Synchronization

/// The streams a package keeps beside the server's files, in `raw/`: the IMU, a log of what
/// happened to the session (tracking with its reason, interruptions, relocalisation, heat,
/// pauses) and a log of mesh anchor changes. They are not listed in the manifest's `files`, so
/// today's server takes the package as before; they travel in the exported and the uploaded package.
///
/// One per package: it runs from Record to Finish, across pauses.
final class RawCapture: Sendable {
    static let eventsFile = "raw/events.jsonl"
    static let anchorsFile = "raw/mesh-anchors.jsonl"

    let directory: URL
    /// The session time of the recording's start. Every stream counts from it, as the package's frames do.
    let origin: TimeInterval
    let motion: MotionRecorder
    private let events: RawLog
    private let anchors: RawLog
    private let filter = Mutex(AnchorLogFilter())

    init(directory: URL, origin: TimeInterval) {
        self.directory = directory
        self.origin = origin
        motion = MotionRecorder(directory: directory, origin: origin)
        events = RawLog(directory: directory, name: Self.eventsFile)
        anchors = RawLog(directory: directory, name: Self.anchorsFile)
    }

    static var fileNames: [String] {
        [eventsFile, anchorsFile] + MotionRecorder.files
    }

    func start() {
        motion.start()
    }

    /// One line of the event log. `time` is on the session clock and defaults to now; `t` counts from `origin`.
    func event(_ name: String, at time: TimeInterval = ProcessInfo.processInfo.systemUptime, _ fields: [String: Any] = [:]) {
        var line = fields
        line["t"] = time - origin
        line["event"] = name
        line["wallClock"] = Date().formatted(.iso8601)
        if let text = Self.json(line) {
            events.append(text)
        }
    }

    /// Logs an added, updated or removed mesh anchor, filtered by `AnchorLogFilter` for updates.
    func anchor(_ operation: String, _ anchor: LoggedAnchor) {
        switch operation {
        case "update":
            guard filter.withLock({ $0.shouldLog(anchor) }) else {
                return
            }
        case "remove":
            filter.withLock { $0.forget(anchor.id) }
        default:
            _ = filter.withLock { $0.shouldLog(anchor) }
        }
        let matrix = anchor.transform
        let columns = [matrix.columns.0, matrix.columns.1, matrix.columns.2, matrix.columns.3]
        let line: [String: Any] = [
            "t": anchor.time - origin, "op": operation, "id": anchor.id.uuidString,
            "transform": columns.flatMap { [$0.x, $0.y, $0.z, $0.w] }.map(Double.init),
            "vertices": anchor.vertexCount, "faces": anchor.faceCount,
        ]
        if let text = Self.json(line) {
            anchors.append(text)
        }
    }

    func flushSoon() {
        events.flushSoon()
        anchors.flushSoon()
        motion.flushSoon()
    }

    /// Stops the IMU and closes every file.
    func close() {
        motion.stop()
        events.close()
        anchors.close()
    }

    /// Size and hash of each raw file that was written.
    func describeFiles() -> [PackageFile] {
        let package = PackageWriter(directory: directory)
        return Self.fileNames.compactMap { name in
            FileManager.default.fileExists(atPath: package.url(name).path) ? try? package.describe(name) : nil
        }
    }

    private static func json(_ object: [String: Any]) -> String? {
        // A non-finite number would raise an Objective-C exception, which `try?` does not catch.
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes]) else {
            return nil
        }
        return String(decoding: data, as: UTF8.self)
    }
}
