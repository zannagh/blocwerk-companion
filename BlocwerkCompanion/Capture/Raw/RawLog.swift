import Foundation

/// Appends lines to one file in the package's `raw/` folder, from any thread. Lines are buffered
/// and written on the log's own queue, so the AR and motion queues never wait for the disk. A
/// write error (for example a full disk) stops this log only; the recording goes on.
///
/// `@unchecked Sendable`: the mutable state is only touched on `queue`.
final class RawLog: @unchecked Sendable {
    private static let flushBytes = 256 * 1024

    let name: String
    private let url: URL
    private let queue: DispatchQueue
    private var handle: FileHandle?
    private var buffer = Data()
    private var isStopped = false

    /// - Parameter name: the path inside the package, for example `raw/events.jsonl`.
    init(directory: URL, name: String, header: String? = nil) {
        self.name = name
        url = directory.appending(path: name)
        queue = DispatchQueue(label: "me.zannagh.blocwerk.ios.raw", qos: .utility)
        if let header {
            append(header)
        }
    }

    func append(_ line: String) {
        queue.async { [self] in
            guard !isStopped else {
                return
            }
            buffer.append(contentsOf: line.utf8)
            buffer.append(UInt8(ascii: "\n"))
            if buffer.count >= Self.flushBytes {
                flush()
            }
        }
    }

    /// Writes what is buffered, for example at a pause, so little is lost if the app ends.
    func flushSoon() {
        queue.async { [self] in
            flush()
        }
    }

    /// Writes the rest and closes the file. Later lines are ignored.
    func close() {
        queue.sync {
            flush()
            try? handle?.close()
            handle = nil
            isStopped = true
        }
    }

    private func flush() {
        guard !buffer.isEmpty, !isStopped else {
            return
        }
        do {
            if handle == nil {
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                FileManager.default.createFile(atPath: url.path, contents: nil)
                handle = try FileHandle(forWritingTo: url)
                try handle?.seekToEnd()
            }
            try handle?.write(contentsOf: buffer)
        } catch {
            isStopped = true
        }
        buffer.removeAll(keepingCapacity: true)
    }
}
