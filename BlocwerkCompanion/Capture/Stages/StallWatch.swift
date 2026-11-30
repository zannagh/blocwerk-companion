import Foundation
import simd

/// Notices when filming adds nothing: the coverage score (area weighted by colour, plus the
/// sharp area) has not grown noticeably for `stallSeconds`. Standing still, or sweeping what is
/// already done, both count. In the far pass, where views add little by design, the distance
/// walked counts too (`walkWeight` per metre), so only standing still stalls there.
struct StallWatch: Equatable, Sendable {
    static let stallSeconds: TimeInterval = 5
    /// Growth smaller than this, in weighted m², is not new data.
    static let noticeable: Float = 0.03
    /// Score per metre walked along the floor when walking counts: 0.3 m is noticeable.
    static let walkWeight: Float = 0.1

    private var best: Float = 0
    private var lastProgress: TimeInterval?
    private var walked: Float = 0
    private var lastPosition: SIMD3<Float>?

    static func score(of summary: CoverageSummary) -> Float {
        let colours = CoverageStatus.allCases.reduce(Float(0)) { total, status in
            total + (summary.area[status] ?? 0) * Float(status.rawValue + 1)
        }
        return colours + summary.sharpArea
    }

    /// - Parameter position: the camera, when walking counts as progress; nil otherwise.
    /// - Returns: whether nothing new has come for `stallSeconds`.
    mutating func note(_ summary: CoverageSummary, walked position: SIMD3<Float>? = nil, at time: TimeInterval) -> Bool {
        if let position {
            if let last = lastPosition {
                walked += simd_distance(SIMD2(position.x, position.z), SIMD2(last.x, last.z))
            }
            lastPosition = position
        }
        // A score that drops (the mesh being rebuilt) and grows back is not new data.
        let score = Self.score(of: summary) + walked * Self.walkWeight
        if lastProgress == nil || score > best + Self.noticeable {
            best = max(best, score)
            lastProgress = time
        }
        return time - (lastProgress ?? time) >= Self.stallSeconds
    }

    /// After a pause or a skip, the clock starts again.
    mutating func restart() {
        lastProgress = nil
        lastPosition = nil
    }
}
