import Foundation

extension ScanUploader {
    /// Sends a large file in chunks, from where the instance's bytes end: after a break, a pause or a relaunch it goes
    /// on from there instead of from the first byte. Each chunk is cut out to a file of its own (a background task
    /// sends from a file) and named by its start, so a chunk task still running from before a relaunch is waited for.
    /// A chunk refused because the instance holds other bytes (409) asks again where to go on; a whole file whose hash
    /// the instance refused at the end (422) starts once more from its first byte.
    func sendChunked(_ file: ScanUploadFile, sender: any ScanFileSending, scanId: UUID, tracker: ScanProgressTracker) async throws {
        // A chunk still on its way from before a relaunch or a pause ends first; the instance's count is asked after it.
        try await sender.finishRunning(scanId: scanId, file: file.name)
        var offset = try await held(file, scanId: scanId, tracker: tracker)
        var conflicts = 0
        var restarts = 0
        while offset < file.bytes {
            let end = min(offset + chunkBytes, file.bytes)
            do {
                offset = try await sendChunk(file, start: offset, end: end, sender: sender, scanId: scanId, tracker: tracker)
                conflicts = 0
            } catch let ScanUploadError.refused(status, _, _) where status == 409 && conflicts < 3 {
                conflicts += 1
                offset = try await held(file, scanId: scanId, tracker: tracker)
            } catch let ScanUploadError.refused(status, _, _) where status == 422 && end == file.bytes && restarts < 1 {
                // Only the last chunk's 422 means the whole file's hash: the instance dropped it, so it starts again.
                restarts += 1
                offset = try await held(file, scanId: scanId, tracker: tracker)
            }
        }
        tracker.stored(file)
    }

    /// The bytes of the file the instance holds.
    private func held(_ file: ScanUploadFile, scanId: UUID, tracker: ScanProgressTracker) async throws -> Int64 {
        let progress = try await attempt(tracker, file.name) { try await api.fileProgress(scanId: scanId, name: file.name) }
        return Self.next(progress, of: file)
    }

    /// Where to go on: the end for a placed file; for every byte held but not checked yet (the request that brought the
    /// last one ended first), the last byte, whose chunk lets the instance check and place the file.
    static func next(_ progress: ScanFileProgress, of file: ScanUploadFile) -> Int64 {
        progress.isReceived ? file.bytes : min(progress.receivedBytes, file.bytes - 1)
    }

    /// Sends `start..<end`; answers where the instance's bytes end now.
    private func sendChunk(
        _ file: ScanUploadFile, start: Int64, end: Int64, sender: any ScanFileSending, scanId: UUID, tracker: ScanProgressTracker
    ) async throws -> Int64 {
        let chunk = try ScanChunkFiles.write(file, scanId: scanId, start: start, end: end, root: chunkRoot)
        defer { ScanChunkFiles.remove(chunk) }
        let body = ScanUploadFile(name: "\(file.name)@\(start)", bytes: chunk.bytes, sha256: chunk.sha256, url: chunk.url)
        let answer = try await attempt(tracker, file.name) {
            let request = try await api.chunkRequest(scanId: scanId, file: file, start: start, end: end, chunkSha256: chunk.sha256)
            return try await sendOnce(request, body: body, sender: sender, tracker: tracker, shownAs: file.name, from: start)
        }
        guard let progress = ScanFileProgress.read(answer.body) else {
            return end
        }
        return Self.next(progress, of: file)
    }
}
