import Foundation

/// What somebody left in a gym's sections and is barred for: a bar starts from that, never from an account.
struct GymBarSubject: Identifiable, Hashable, Sendable {
    let kind: ReportKind?
    let targetId: UUID
    /// The report it starts from, which still works once the thing itself is deleted.
    var reportId: UUID?

    var id: UUID { reportId ?? targetId }

    /// Nil for what nobody can be barred for.
    init?(_ target: ReportTarget) {
        guard target.isInGym, [.comment, .betaVideo, .boulder, .disputeMessage].contains(target.kind) else {
            return nil
        }
        kind = target.kind
        targetId = target.targetId
    }

    init(_ report: GymReport) {
        kind = report.reportKind
        targetId = report.targetId
        reportId = report.id
    }

    var question: String {
        let did = switch kind {
        case .boulder: "added this boulder"
        case .betaVideo: "uploaded this video"
        default: "wrote this comment"
        }
        return "Bar whoever \(did)? They can still read, but no longer log, rate, vote or write in this gym's sections. "
            + "What they added stays."
    }
}
