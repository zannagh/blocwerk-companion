import Foundation

extension ScanUploader {
    /// Sends a round's files, the lanes side by side: large files, packs of small files (when the instance takes
    /// them), and small files on their own. The first file that cannot be sent stops the others: the error leaves the
    /// group's body at once, which cancels the other lanes (`waitForAll` would let them drain first).
    func send(_ plan: ScanUploadPlan, scanId: UUID, tracker: ScanProgressTracker) async throws {
        let packs = ScanPackPlanner.packs(plan.small, maxBytes: plan.maxPackBytes.map { min($0, packBytes) })
        let packed = Set(packs.joined().map(\.name))
        let alone = plan.small.filter { !packed.contains($0.name) }
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try await lane(plan.large, limit: largeLimit, sender: large, scanId: scanId, tracker: tracker) }
            group.addTask { try await packLane(packs, scanId: scanId, tracker: tracker) }
            group.addTask { try await lane(alone, limit: smallLimit, sender: small, scanId: scanId, tracker: tracker) }
            while try await group.next() != nil {}
        }
    }

    /// At most `limit` files of one lane at a time.
    func lane(
        _ files: [ScanUploadFile], limit: Int, sender: any ScanFileSending, scanId: UUID, tracker: ScanProgressTracker
    ) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            var next = files.makeIterator()
            for _ in 0..<max(limit, 1) {
                guard let file = next.next() else {
                    break
                }
                group.addTask { try await sendFile(file, sender: sender, scanId: scanId, tracker: tracker) }
            }
            while try await group.next() != nil {
                if let file = next.next() {
                    group.addTask { try await sendFile(file, sender: sender, scanId: scanId, tracker: tracker) }
                }
            }
        }
    }

    func sendFile(
        _ file: ScanUploadFile, sender: any ScanFileSending, scanId: UUID, tracker: ScanProgressTracker
    ) async throws {
        if file.bytes > chunkBytes {
            try await sendChunked(file, sender: sender, scanId: scanId, tracker: tracker)
            return
        }
        try await attempt(tracker, file.name) {
            let request = try await api.fileRequest(scanId: scanId, file: file)
            _ = try await sendOnce(request, body: file, sender: sender, tracker: tracker, shownAs: file.name, from: 0)
        }
        tracker.stored(file)
    }

    /// One request with `body`; answers the instance's answer, or throws why it failed (a 401 signs out once). Progress
    /// shows under `shownAs`, counted from `from`. A refusal's `Retry-After` goes to `note`.
    func sendOnce(
        _ request: URLRequest, body: ScanUploadFile, sender: any ScanFileSending, tracker: ScanProgressTracker, shownAs name: String,
        from offset: Int64, note: ScanAnswerNote? = nil
    ) async throws -> ScanFileAnswer {
        let answer: ScanFileAnswer
        do {
            answer = try await sender.send(request, file: body) { sent in
                tracker.sending(name, bytes: offset + sent)
            }
        } catch {
            fallBack(tracker, name, to: offset)
            try Task.checkCancellation()
            throw ScanUploadError.transport(error)
        }
        if let error = answer.error {
            note?.retryAfter = answer.retryAfter
            fallBack(tracker, name, to: offset)
            if error == .signedOut, tracker.claimSignOut() {
                await api.client.onUnauthorized()
            }
            throw error
        }
        return answer
    }

    /// A failed send starts again from `offset`: the bytes before it (earlier chunks) stay counted.
    private func fallBack(_ tracker: ScanProgressTracker, _ name: String, to offset: Int64) {
        if offset > 0 {
            tracker.sending(name, bytes: offset)
        } else {
            tracker.failed(name)
        }
    }
}
