import Foundation

extension ScanUploader {
    /// Sends a round's files, both lanes side by side. The first file that cannot be sent stops the others.
    func send(_ plan: ScanUploadPlan, scanId: UUID, tracker: ScanProgressTracker) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try await lane(plan.large, limit: largeLimit, sender: large, scanId: scanId, tracker: tracker) }
            group.addTask { try await lane(plan.small, limit: smallLimit, sender: small, scanId: scanId, tracker: tracker) }
            try await group.waitForAll()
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
        try await attempt(tracker) {
            let request = try await api.fileRequest(scanId: scanId, file: file)
            let answer: ScanFileAnswer
            do {
                answer = try await sender.send(request, file: file) { sent in
                    Task { await tracker.sending(file.name, bytes: sent) }
                }
            } catch {
                await tracker.failed(file.name)
                try Task.checkCancellation()
                throw ScanUploadError.transport(error)
            }
            if let error = answer.error {
                await tracker.failed(file.name)
                if error == .signedOut {
                    await api.client.onUnauthorized()
                }
                throw error
            }
            await tracker.stored(file)
        }
    }
}
