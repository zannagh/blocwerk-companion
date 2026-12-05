import Foundation

/// Adds up a round's progress: what the instance held at its begin, the files done since and the bytes of each file on
/// its way. Every change goes to `report`.
actor ScanProgressTracker {
    private let report: @Sendable (ScanUploadProgress) -> Void
    private var phase = ScanUploadPhase.starting
    private var base: Int64 = 0
    private var total: Int64 = 0
    private var filesLeft = 0
    private var done: Int64 = 0
    private var inFlight: [String: Int64] = [:]
    /// Files stored this round: a late progress report of theirs is dropped.
    private var storedNames: Set<String> = []

    init(report: @escaping @Sendable (ScanUploadProgress) -> Void) {
        self.report = report
    }

    func start(_ plan: ScanUploadPlan) {
        base = plan.receivedBytes
        total = plan.totalBytes
        filesLeft = plan.large.count + plan.small.count
        done = 0
        inFlight = [:]
        storedNames = []
        set(.sending)
    }

    func set(_ phase: ScanUploadPhase) {
        self.phase = phase
        publish()
    }

    func sending(_ name: String, bytes: Int64) {
        guard !storedNames.contains(name) else {
            return
        }
        inFlight[name] = bytes
        publish()
    }

    func stored(_ file: ScanUploadFile) {
        inFlight[file.name] = nil
        storedNames.insert(file.name)
        done += file.bytes
        filesLeft = max(filesLeft - 1, 0)
        if case .waiting = phase {
            phase = .sending
        }
        publish()
    }

    /// A send that failed starts again from its first byte.
    func failed(_ name: String) {
        inFlight[name] = nil
        publish()
    }

    func received(_ state: ScanServerState) {
        base = state.totalBytes
        total = state.totalBytes
        done = 0
        inFlight = [:]
        filesLeft = 0
        set(.received)
    }

    private func publish() {
        let sent = base + done + inFlight.values.reduce(0, +)
        report(ScanUploadProgress(phase: phase, sentBytes: min(sent, total), totalBytes: total, filesLeft: filesLeft))
    }
}
