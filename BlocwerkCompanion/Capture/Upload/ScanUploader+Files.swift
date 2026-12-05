import Foundation

extension ScanUploader {
    /// Sends a round's files, both lanes side by side. The first file that cannot be sent stops the others: the error
    /// leaves the group's body at once, which cancels the other lane (`waitForAll` would let it drain first).
    func send(_ plan: ScanUploadPlan, scanId: UUID, tracker: ScanProgressTracker) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try await lane(plan.large, limit: largeLimit, sender: large, scanId: scanId, tracker: tracker) }
            group.addTask { try await lane(plan.small, limit: smallLimit, sender: small, scanId: scanId, tracker: tracker) }
            while try await group.next() != nil {}
        }
    }

    /// At most `limit` files of one lane at a time.
    private func lane(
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

    private func sendFile(
        _ file: ScanUploadFile, sender: any ScanFileSending, scanId: UUID, tracker: ScanProgressTracker
    ) async throws {
        try await attempt(tracker, file.name) {
            let request = try await api.fileRequest(scanId: scanId, file: file)
            let answer: ScanFileAnswer
            do {
                answer = try await sender.send(request, file: file) { sent in
                    tracker.sending(file.name, bytes: sent)
                }
            } catch {
                tracker.failed(file.name)
                try Task.checkCancellation()
                throw ScanUploadError.transport(error)
            }
            if let error = answer.error {
                tracker.failed(file.name)
                if error == .signedOut, tracker.claimSignOut() {
                    await api.client.onUnauthorized()
                }
                throw error
            }
            tracker.stored(file)
        }
    }
}
