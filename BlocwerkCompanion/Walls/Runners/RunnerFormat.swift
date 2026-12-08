import Foundation

/// The web runner card's sentences (`WallGpuRunnersPanel`, `GpuRunnerRow`).
enum RunnerFormat {
    /// `just now`, `5 min ago`, `3 h ago`, `4 days ago` or `never`.
    static func ago(_ date: Date?, now: Date = .now) -> String {
        guard let date else {
            return "never"
        }
        let seconds = now.timeIntervalSince(date)
        if seconds < 60 {
            return "just now"
        }
        if seconds < 3_600 {
            return "\(Int(seconds / 60)) min ago"
        }
        if seconds < 48 * 3_600 {
            return "\(Int(seconds / 3_600)) h ago"
        }
        return "\(Int(seconds / 86_400)) days ago"
    }

    static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded())) %"
    }

    static func jobLabel(_ job: RunnerJob) -> String {
        switch job.status {
        case "Queued": "Waiting: \(job.stage ?? "for a 3D runner")"
        case "Succeeded": job.kind == "textures" ? "Rendered; installing on the server" : "Trained; finishing on the server"
        default: "On runner \u{201C}\(job.runnerName ?? "")\u{201D}: \(job.stage ?? "") (\(percent(job.progress)))"
        }
    }

    static func jobHint(_ job: RunnerJob, now: Date = .now) -> String {
        let what = job.kind == "textures" ? "Wall textures" : "\(job.quality) quality"
        return "\(what) · queued \(ago(job.createdAt, now: now))" + (job.attempts > 1 ? " · claim \(job.attempts)" : "")
    }

    static func status(_ runner: RunnerInfo, now: Date = .now) -> String {
        runner.isOnline ? "online" : "offline · last seen \(ago(runner.lastSeenAt, now: now))"
    }

    /// Who offers a runner that is not this reader's: `serves this wall by Ann` or `shared by Ann`.
    static func owner(_ runner: RunnerInfo) -> String? {
        guard !runner.isMine, !runner.isRevoked else {
            return nil
        }
        return "\(runner.servesThisWall ? "serves this wall" : "shared") by \(runner.ownerName)"
    }

    static func capabilities(_ runner: RunnerInfo) -> String {
        "\(machine(runner.capabilities)) · key \(runner.keyPrefix)… · \(runner.wallCount) wall(s)"
    }

    static func machine(_ c: RunnerCapabilities) -> String {
        if c.gpuName == nil, c.runnerVersion == nil {
            return "has not connected yet"
        }
        let vram = c.vramMb.map { " (\((Double($0) / 1_024).formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US")))) GB)" } ?? ""
        let max = c.maxQuality.map { " · up to \($0) quality" } ?? ""
        let platform = c.platform.map { " · \($0)" } ?? ""
        return "\(c.gpuName ?? "unknown GPU")\(vram)\(max)\(platform) · runner \(c.runnerVersion ?? "?")"
    }

    /// The runner's work right now; nil when it is offline and idle.
    static func work(_ runner: RunnerInfo) -> String? {
        if let job = runner.currentJob {
            if job.otherWall {
                return "Busy with another wall's job."
            }
            return "Working\(job.wallName.map { " on \($0)" } ?? ""): \(job.stage ?? "") (\(percent(job.progress)))"
        }
        return runner.isOnline ? "Idle, waiting for work." : nil
    }

    static func approvalQuestion(_ runner: RunnerInfo) -> String {
        "Let \u{201C}\(runner.name)\u{201D} of \(runner.ownerName) train this wall?"
    }

    /// What approving a shared runner means, as the web card's note says it.
    static let approvalWarning = "This wall's capture photos (metadata removed) then go to that machine, which someone else "
        + "owns, whenever none of this wall's own runners is online."
}
