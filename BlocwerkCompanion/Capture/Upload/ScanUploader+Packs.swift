import Foundation

extension ScanUploader {
    /// Sends the packs, `packLimit` at a time, on the background session (a pack is tens of MB). A pack the instance
    /// refuses for its contents (400 or 422) is not lost: its files go one by one, each with its own check.
    func packLane(_ packs: [[ScanUploadFile]], scanId: UUID, tracker: ScanProgressTracker) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            var next = packs.makeIterator()
            for _ in 0..<max(packLimit, 1) {
                guard let pack = next.next() else {
                    break
                }
                group.addTask { try await sendPack(pack, scanId: scanId, tracker: tracker) }
            }
            while try await group.next() != nil {
                if let pack = next.next() {
                    group.addTask { try await sendPack(pack, scanId: scanId, tracker: tracker) }
                }
            }
        }
    }

    private func sendPack(_ files: [ScanUploadFile], scanId: UUID, tracker: ScanProgressTracker) async throws {
        let shownAs = "pack:\(files[0].name)"
        let received: Set<String>
        do {
            received = try await sendPackOnce(files, scanId: scanId, tracker: tracker, shownAs: shownAs)
        } catch let ScanUploadError.refused(status, _, _) where status == 400 || status == 422 {
            received = []
        }
        // The pack's own progress goes either way; its files count as stored or are sent on their own below.
        tracker.failed(shownAs)
        for file in files {
            if received.contains(file.name) {
                tracker.stored(file)
            } else {
                try await sendFile(file, sender: small, scanId: scanId, tracker: tracker)
            }
        }
    }

    /// One pack request, tried again like any call; answers the files the instance holds. An answer this app cannot
    /// read is not taken as "none arrived": the scan's state says which of the pack's files the instance holds.
    private func sendPackOnce(
        _ files: [ScanUploadFile], scanId: UUID, tracker: ScanProgressTracker, shownAs: String
    ) async throws -> Set<String> {
        let pack = try ScanPackFiles.write(files, scanId: scanId, root: chunkRoot)
        defer { ScanPackFiles.remove(pack) }
        // Named by its files: after a relaunch, a still-running task of the very same pack is waited for, not sent twice.
        let body = ScanUploadFile(name: "pack@\(ScanPackFiles.id(files))", bytes: pack.bytes, sha256: "", url: pack.url)
        let answer = try await attempt(tracker, shownAs) {
            let request = try await api.packRequest(scanId: scanId)
            return try await sendOnce(request, body: body, sender: large, tracker: tracker, shownAs: shownAs, from: 0)
        }
        if let read = ScanPackAnswer.read(answer.body) {
            return Set(read.received)
        }
        let state = try await attempt(tracker, shownAs) { try await api.state(scanId: scanId) }
        let missing = Set(state.missing)
        return Set(files.map(\.name).filter { !missing.contains($0) })
    }
}
