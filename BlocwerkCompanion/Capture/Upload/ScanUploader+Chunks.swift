import Foundation

extension ScanUploader {
    /// Sends a large file in chunks, from where the instance's bytes end: after a break, a pause or a relaunch it goes
    /// on from there instead of from the first byte. Each chunk is cut out to a file of its own (a background task
    /// sends from a file) and named by its start, so a chunk task still running from before a relaunch is waited for.
    /// While the file goes, its chain (`ScanChunkChain`) lets the background session start the next chunk itself when
    /// one ends well, also with the app suspended: after each chunk the run waits for the chunks the session started,
    /// then asks the instance's count again. Refusals: see `recover`.
    func sendChunked(_ file: ScanUploadFile, sender: any ScanFileSending, scanId: UUID, tracker: ScanProgressTracker) async throws {
        if let origin = ScanTaskKey.origin(of: api.client.baseURL) {
            ScanChunkInstance.set(origin, root: chunkRoot)
            try? ScanChunkChain(file: file, chunkBytes: chunkBytes, origin: origin).save(file.name, scanId: scanId, root: chunkRoot)
        }
        defer { ScanChunkChain.remove(file.name, scanId: scanId, root: chunkRoot) }
        // A chunk still on its way from before a relaunch or a pause ends first (with the chunks the session started
        // after it); the instance's count is asked after them.
        try await sender.finishRunning(scanId: scanId, file: file.name) { tracker.sending(file.name, bytes: $0) }
        var offset = try await held(file, scanId: scanId, tracker: tracker)
        var refusals = ScanChunkRefusals()
        while offset < file.bytes {
            let end = min(offset + chunkBytes, file.bytes)
            let note = ScanAnswerNote()
            do {
                offset = try await sendChunk(file, start: offset, end: end, sender: sender, scanId: scanId, tracker: tracker, note: note)
            } catch let error as ScanUploadError {
                let at = ScanChunkSpan(file: file, start: offset, end: end, scanId: scanId)
                offset = try await recover(from: error, at: at, refusals: &refusals, retryAfter: note.retryAfter, tracker: tracker)
                continue
            }
            refusals.chunkSent()
            if try await sender.finishRunning(scanId: scanId, file: file.name, progress: { tracker.sending(file.name, bytes: $0) }) {
                offset = try await held(file, scanId: scanId, tracker: tracker)
            }
        }
        tracker.stored(file)
    }

    /// Where a refused chunk goes on:
    /// - 409 with the instance's count moved (it holds other bytes): from its count, up to 3 times in a row.
    /// - 409 with the count where it was (the instance is short of free space): the same chunk after a wait.
    /// - the last chunk's 422 (the whole file's hash; the instance dropped it): once more from the instance's count.
    /// - a middle chunk's 422 (its bytes or hash): once more, cut out again from the file.
    /// Anything else stops the upload.
    private func recover(
        from error: ScanUploadError, at chunk: ScanChunkSpan, refusals: inout ScanChunkRefusals, retryAfter: Int?, tracker: ScanProgressTracker
    ) async throws -> Int64 {
        guard case .refused(let status, _, _) = error else {
            throw error
        }
        let file = chunk.file
        let isLast = chunk.end == file.bytes
        switch status {
        case 409:
            let now = try await held(file, scanId: chunk.scanId, tracker: tracker)
            if now != chunk.start {
                guard refusals.conflicts < 3 else {
                    throw error
                }
                refusals.conflicts += 1
                return now
            }
            tracker.waiting(file.name, error)
            try await sleep(refusals.fullWait(retryAfter: retryAfter))
            tracker.recovered(file.name)
            return chunk.start
        case 422 where isLast && refusals.restarts < 1:
            refusals.restarts += 1
        case 422 where !isLast && refusals.badChunks < 1:
            refusals.badChunks += 1
        default:
            throw error
        }
        return try await held(file, scanId: chunk.scanId, tracker: tracker)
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
        _ file: ScanUploadFile, start: Int64, end: Int64, sender: any ScanFileSending, scanId: UUID, tracker: ScanProgressTracker,
        note: ScanAnswerNote
    ) async throws -> Int64 {
        let chunk = try ScanChunkFiles.write(file, scanId: scanId, start: start, end: end, root: chunkRoot)
        defer { ScanChunkFiles.remove(chunk) }
        let body = ScanUploadFile(name: "\(file.name)@\(start)", bytes: chunk.bytes, sha256: chunk.sha256, url: chunk.url)
        let answer = try await attempt(tracker, file.name) {
            let request = try await api.chunkRequest(scanId: scanId, file: file, start: start, end: end, chunkSha256: chunk.sha256)
            return try await sendOnce(request, body: body, sender: sender, tracker: tracker, shownAs: file.name, from: start, note: note)
        }
        guard let progress = ScanFileProgress.read(answer.body) else {
            return end
        }
        return Self.next(progress, of: file)
    }
}

