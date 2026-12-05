import Foundation
import Synchronization

/// Adds up a round's progress: what the instance held at its begin, the files done since and the bytes of each file on
/// its way. Every change goes to `report`. Updates are taken and reported in the order they are made (a lock, not an
/// actor), so a file's last progress never lands after its end.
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

        var progress: ScanUploadProgress {
            let sent = base + done + inFlight.values.reduce(0, +)
            return ScanUploadProgress(phase: phase, sentBytes: min(sent, total), totalBytes: total, filesLeft: filesLeft)
        }
    }

    private let state = Mutex(State())
    private let report: @Sendable (ScanUploadProgress) -> Void

    init(report: @escaping @Sendable (ScanUploadProgress) -> Void) {
        self.report = report
    }

    func start(_ plan: ScanUploadPlan) {
        update {
            $0 = State(phase: .sending, base: plan.receivedBytes, total: plan.totalBytes, filesLeft: plan.large.count + plan.small.count)
        }
    }

    func set(_ phase: ScanUploadPhase) {
        update { $0.phase = phase }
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
            if case .waiting = $0.phase {
                $0.phase = .sending
            }
        }
    }

    /// A send that failed starts again from its first byte.
    func failed(_ name: String) {
        update { $0.inFlight[name] = nil }
    }

    func received(_ server: ScanServerState) {
        update { $0 = State(phase: .received, base: server.totalBytes, total: server.totalBytes) }
    }

    /// Reports under the lock, so the reports keep the order of the changes.
    private func update(_ change: (inout State) -> Void) {
        state.withLock { state in
            change(&state)
            report(state.progress)
        }
    }
}
