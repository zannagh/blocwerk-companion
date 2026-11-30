import Foundation

/// Notices when filming adds nothing: the coverage score (area weighted by colour, plus the
/// sharp area) has not grown noticeably for `stallSeconds`. Standing still, or sweeping what is
/// already done, both count.
struct StallWatch: Equatable, Sendable {
    static let stallSeconds: TimeInterval = 5
    /// Growth smaller than this, in weighted m², is not new data.
    static let noticeable: Float = 0.03

    private var best: Float = 0
    private var lastProgress: TimeInterval?

    static func score(of summary: CoverageSummary) -> Float {
        let colours = CoverageStatus.allCases.reduce(Float(0)) { total, status in
            total + (summary.area[status] ?? 0) * Float(status.rawValue + 1)
        }
        return colours + summary.sharpArea
    }

    /// - Returns: whether nothing new has come for `stallSeconds`.
    mutating func note(_ summary: CoverageSummary, at time: TimeInterval) -> Bool {
        let score = Self.score(of: summary)
        if lastProgress == nil || score > best + Self.noticeable {
            best = score
            lastProgress = time
        }
        best = min(best, score)
        return time - (lastProgress ?? time) >= Self.stallSeconds
    }

    /// After a pause or a skip, the clock starts again.
    mutating func restart() {
        lastProgress = nil
    }
}
