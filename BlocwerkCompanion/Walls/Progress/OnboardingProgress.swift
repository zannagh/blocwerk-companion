import Foundation

/// What a wall being set up shows from its jobs: the photos searched for holds, the outlines traced on them, and the
/// scan that is processed, each while it is queued or running.
struct OnboardingProgress: Equatable, Sendable {
    /// One kind of work: photos done of all photos, over all its batches.
    struct Photos: Equatable, Sendable {
        let done: Int
        let total: Int
        let isRunning: Bool

        var fraction: Double? {
            total > 0 ? min(1, Double(done) / Double(total)) : nil
        }
    }

    let holdDetection: Photos?
    let holdOutline: Photos?
    /// The scan job that is queued or running.
    let scan: JobProgressItem?

    var isEmpty: Bool {
        holdDetection == nil && holdOutline == nil && scan == nil
    }

    init(_ snapshot: JobProgressSnapshot) {
        holdDetection = Self.photos(of: "holdDetection", in: snapshot.jobs)
        holdOutline = Self.photos(of: "holdOutline", in: snapshot.jobs)
        scan = snapshot.jobs.first { $0.kind == "gpuScan" && $0.isActive }
    }

    /// The batches of `kind` still queued or running are added up (those that ended an earlier run are not this run's).
    /// Nothing while none of them is active: what ended is not news.
    private static func photos(of kind: String, in jobs: [JobProgressItem]) -> Photos? {
        let batches = jobs.filter { $0.kind == kind && $0.isActive }
        guard !batches.isEmpty else {
            return nil
        }
        let total = batches.reduce(0) { $0 + max(0, $1.totalSteps ?? 0) }
        let done = batches.reduce(0) { $0 + min(max(0, $1.step ?? 0), max(0, $1.totalSteps ?? 0)) }
        return Photos(done: done, total: total, isRunning: batches.contains { $0.state == "running" })
    }

    /// "about 3 min left", "about 40 s left"; nil when the server does not know.
    static func remaining(_ seconds: Double?) -> String? {
        guard let seconds, seconds.isFinite, seconds >= 0 else {
            return nil
        }
        if seconds < 60 {
            return "less than a minute left"
        }
        let minutes = Int((seconds / 60).rounded())
        if minutes < 60 {
            return "about \(minutes) min left"
        }
        let hours = minutes / 60
        let rest = minutes % 60
        return rest == 0 ? "about \(hours) h left" : "about \(hours) h \(rest) min left"
    }
}
