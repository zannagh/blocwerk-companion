import Foundation
import Synchronization

/// Adds up a run's progress: what the instance held at the round's begin, the files done since and the bytes of each
/// file on its way, and which calls are waiting before a retry (one lane waiting does not hide the other's progress,
/// and a call that succeeds again stops waiting). Each change goes to `report` outside the lock, numbered, so the
/// receiver can keep the newest.
final class ScanProgressTracker: Sendable {
    private struct State {
        var phase = ScanUploadPhase.starting
        var base: Int64 = 0
        var total: Int64 = 0
        var filesLeft = 0
        var done: Int64 = 0
        var inFlight: [String: Int64] = [:]
        /// Files stored this round: a progress report of theirs is dropped.
        var storedNames: Set<String> = []
        /// Calls waiting before their next try, by what they send ("begin", "commit" or a file name).
        var waits: [String: ScanUploadError] = [:]
        var lastWait: String?
        var sequence = 0
        var signedOut = false

        var progress: ScanUploadProgress {
            let sent = base + done + inFlight.values.reduce(0, +)
            let shown = lastWait.flatMap { waits[$0] }.map(ScanUploadPhase.waiting) ?? waits.values.first.map(ScanUploadPhase.waiting) ?? phase
            return ScanUploadProgress(phase: shown, sentBytes: min(sent, total), totalBytes: total, filesLeft: filesLeft, sequence: sequence)
        }
    }

    private let state = Mutex(State())
    private let report: @Sendable (ScanUploadProgress) -> Void

    init(report: @escaping @Sendable (ScanUploadProgress) -> Void) {
        self.report = report
    }

    func start(_ plan: ScanUploadPlan) {
        update {
            $0.phase = .sending
            $0.base = plan.receivedBytes
            $0.total = plan.totalBytes
            $0.filesLeft = plan.large.count + plan.small.count
            $0.done = 0
            $0.inFlight = [:]
            $0.storedNames = []
        }
    }

    func set(_ phase: ScanUploadPhase) {
        update { $0.phase = phase }
    }

    func waiting(_ label: String, _ error: ScanUploadError) {
        update {
            $0.waits[label] = error
            $0.lastWait = label
        }
    }

    func recovered(_ label: String) {
        update { $0.waits[label] = nil }
    }

    func sending(_ name: String, bytes: Int64) {
        update {
            if !$0.storedNames.contains(name) {
                $0.inFlight[name] = bytes
            }
        }
    }

    func stored(_ file: ScanUploadFile) {
        update {
            $0.inFlight[file.name] = nil
            $0.storedNames.insert(file.name)
            $0.done += file.bytes
            $0.filesLeft = max($0.filesLeft - 1, 0)
        }
    }

    /// A send that failed starts again from its first byte.
    func failed(_ name: String) {
        update { $0.inFlight[name] = nil }
    }

    func received(_ server: ScanServerState) {
        update {
            $0.phase = .received
            $0.base = server.totalBytes
            $0.total = server.totalBytes
            $0.done = 0
            $0.inFlight = [:]
            $0.filesLeft = 0
            $0.waits = [:]
        }
    }

    /// True for the first caller only: several files refused with 401 sign out once.
    func claimSignOut() -> Bool {
        state.withLock { state in
            defer { state.signedOut = true }
            return !state.signedOut
        }
    }

    private func update(_ change: (inout State) -> Void) {
        let progress = state.withLock { state in
            change(&state)
            state.sequence += 1
            return state.progress
        }
        report(progress)
    }
}
