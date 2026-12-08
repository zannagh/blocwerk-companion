import Foundation

/// Uploads one saved scan to one wall: begin with the manifest, send what the instance misses (large files two at a
/// time, small ones eight at a time), begin again to confirm nothing is missing, commit. Calls that fail in a way that
/// passes are tried again after growing waits; a refusal (403, 409, 413, 422 …) or a lost sign-in stops the upload with
/// the instance's sentence, and so does a file whose tries ran out (no connection for about a minute): the first file that
/// fails stops the whole run. Running it again later goes on where it stopped: the begin answers what is still missing.
struct ScanUploader: Sendable {
    let api: ScanUploadAPI
    /// Video pieces, the mesh and large streams; U4 puts these on a background session.
    let large: any ScanFileSending
    /// Depth and confidence maps, photos and small streams, while the app is open.
    let small: any ScanFileSending
    var retry = ScanRetryPolicy()
    var largeLimit = 2
    var smallLimit = 8
    /// Files larger than this go up in chunks of this size, each its own request, so a slow line never meets a proxy's
    /// time limit and a broken file goes on from what arrived (the instance takes up to 32 MiB a chunk).
    var chunkBytes: Int64 = 16 * 1024 * 1024
    /// Packs of small files are at most this large (and no larger than the instance takes).
    var packBytes: Int64 = 48 * 1024 * 1024
    /// Packs sent at a time, on the background session.
    var packLimit = 2
    /// Where chunk files are cut out to.
    var chunkRoot = ScanChunkFiles.root
    /// Begins in a row that still find files missing after every file was sent, before giving up.
    var maxRounds = 4
    var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

    /// Runs the upload to its end; answers the instance's state once it has received the scan.
    func run(
        _ package: ScanUploadPackage, report: @escaping @Sendable (ScanUploadProgress) -> Void = { _ in }
    ) async throws -> ScanServerState {
        let tracker = ScanProgressTracker(report: report)
        var lastError = ScanUploadError.package("The instance still misses files after every file was sent.")
        for _ in 0..<maxRounds {
            tracker.set(.starting)
            let state = try await attempt(tracker, "begin") { try await api.begin(manifest: package.manifest) }
            if state.isReceived {
                tracker.received(state)
                return state
            }
            let plan = try ScanUploadPlan(state: state, package: package)
            tracker.start(plan)
            if plan.isEmpty {
                do {
                    return try await commit(package, tracker: tracker)
                } catch let error as ScanUploadError {
                    // 409 lists files the instance lost since the begin: the next round sends them.
                    guard case .refused(409, _, let problems) = error, !problems.isEmpty else {
                        throw error
                    }
                    lastError = error
                    continue
                }
            }
            try await send(plan, scanId: package.scanId, tracker: tracker)
        }
        throw lastError
    }

    private func commit(_ package: ScanUploadPackage, tracker: ScanProgressTracker) async throws -> ScanServerState {
        tracker.set(.committing)
        let state = try await attempt(tracker, "commit") { try await api.commit(scanId: package.scanId) }
        guard state.isReceived else {
            throw ScanUploadError.unexpectedAnswer
        }
        tracker.received(state)
        return state
    }

    /// Runs `operation`, waiting and trying again while it fails in a way that passes. `label` names the call while it
    /// waits, so the progress shows waiting only as long as some call does.
    func attempt<T: Sendable>(
        _ tracker: ScanProgressTracker, _ label: String, _ operation: () async throws -> T
    ) async throws -> T {
        var tries = 1
        defer { tracker.recovered(label) }
        while true {
            do {
                return try await operation()
            } catch let error as ScanUploadError {
                guard let wait = retry.delay(after: tries, error: error) else {
                    throw error
                }
                tracker.waiting(label, error)
                try await sleep(wait)
                tries += 1
            }
        }
    }
}
