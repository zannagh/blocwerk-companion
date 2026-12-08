import Foundation

/// Decides, when a chunk task ends, whether the background session sends the file's next chunk by itself: only when the
/// instance took the chunk whole (200, its count now at the chunk's end, the file not complete) and the file's chain is
/// still there (a run sends it, or sent it when the app was ended) and its instance is still the one runs send to (no
/// sign-out or switch since). The next chunk's request is the ended one's with the
/// next range and hash: its key was put in when the app was open, so nothing has to read the key now. Everything else
/// (a refusal, no answer, a pause) is left to the run, which goes on from the instance's count when the app runs again.
enum ScanChunkChainer {
    static func next(
        after key: ScanTaskKey, request: URLRequest?, result: Result<ScanFileAnswer, any Error>, root: URL = ScanChunkFiles.root
    ) -> ScanChunkStep? {
        guard case .success(let answer) = result, answer.isStored, let request, let (file, _) = split(key.name),
              let range = range(request), let progress = ScanFileProgress.read(answer.body), !progress.isReceived,
              progress.receivedBytes == range.end, let chain = ScanChunkChain.load(file, scanId: key.scanId, root: root),
              chain.origin == key.origin, ScanChunkInstance.current(root: root) == key.origin,
              chain.bytes == progress.bytes, range.end < chain.bytes, chain.chunkBytes > 0
        else {
            return nil
        }
        let start = range.end
        let end = min(start + chain.chunkBytes, chain.bytes)
        let source = ScanUploadFile(name: file, bytes: chain.bytes, sha256: "", url: chain.sourceURL)
        guard let chunk = try? ScanChunkFiles.write(source, scanId: key.scanId, start: start, end: end, root: root) else {
            return nil
        }
        var next = request
        next.setValue("bytes \(start)-\(end - 1)/\(chain.bytes)", forHTTPHeaderField: "Content-Range")
        next.setValue(chunk.sha256, forHTTPHeaderField: "X-Chunk-SHA256")
        var nextKey = key
        nextKey.name = "\(file)@\(start)"
        return ScanChunkStep(key: nextKey, request: next, file: chunk.url)
    }

    /// The file and start of a chunk task's name (`file@start`); nil for a whole file or a pack.
    static func split(_ name: String) -> (file: String, start: Int64)? {
        guard !name.hasPrefix("pack@"), let at = name.lastIndex(of: "@"), let start = Int64(name[name.index(after: at)...]) else {
            return nil
        }
        let file = String(name[..<at])
        return file.isEmpty ? nil : (file, start)
    }

    /// `start..<end` from `Content-Range: bytes start-last/total`.
    static func range(_ request: URLRequest) -> (start: Int64, end: Int64)? {
        guard let header = request.value(forHTTPHeaderField: "Content-Range"), header.hasPrefix("bytes ") else {
            return nil
        }
        let parts = header.dropFirst(6).split(whereSeparator: { $0 == "-" || $0 == "/" }).compactMap { Int64($0) }
        return parts.count == 3 ? (parts[0], parts[1] + 1) : nil
    }

    /// Whether another task than `taskId` still sends part of the file of `key`: then the session starts nothing.
    static func isBusy(_ key: ScanTaskKey, file: String, taskId: Int, running: [ScanRunningTask]) -> Bool {
        running.contains { other in
            other.id != taskId && other.key.scanId == key.scanId && other.key.origin == key.origin
                && (other.key.name == file || other.key.name.hasPrefix("\(file)@"))
        }
    }
}
