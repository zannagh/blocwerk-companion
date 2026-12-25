import Foundation
@testable import Blocwerk

/// Findings for the look-over's tests, and what an answer turns them into.
enum LookOverFindingMaking {
    static func finding(
        _ kind: LookOverKind, boulders: Int = 0, holdKept: Bool = false, covered: Bool = false, other: UUID? = nil,
        looksUnchanged: Bool = false, confidence: Double? = nil, overlap: Double = 0, status: Int = 0, id: UUID = UUID()
    ) -> LookOverFinding {
        var finding = LookOverFinding(
            id: id, kind: kind, status: status, otherHoldId: other, confidence: confidence,
            boulders: (0..<boulders).map { LookOverFindingBoulder(id: UUID(), name: "B\($0)") }, holdKept: holdKept,
            covered: covered, overlap: overlap, looksUnchanged: looksUnchanged)
        finding.details.holdId = UUID()
        return finding
    }

    /// As the server says it afterwards: settled, a hold it could not find no longer kept, its boulders still there.
    static func answered(_ f: LookOverFinding) -> LookOverFinding {
        var after = LookOverFinding(
            id: f.id, kind: f.kind, status: 1, otherHoldId: f.otherHoldId, confidence: f.confidence, boulders: f.boulders,
            covered: f.covered, overlap: f.overlap, looksUnchanged: f.looksUnchanged)
        after.details = f.details
        after.details.answer = .settle
        after.keptAtUpdate = f.holdKept || f.keptAtUpdate
        return after
    }
}
