import Foundation

/// A report from a gym's sections, for the people who run it. It says neither who reported nor whose it is.
struct GymReport: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let sectionName: String
    /// See `ReportKind`.
    let kind: String
    let targetId: UUID
    /// See `ReportReason`.
    let reason: String
    let note: String?
    /// Without names; nil for a clip, a closed report and a comment that is gone.
    let text: String?
    /// `Open`, `Dismissed` or `Removed`.
    let status: String
    let createdAt: Date

    var isOpen: Bool { status == "Open" }
    var isRemoved: Bool { status == "Removed" }
    var isBoulder: Bool { reportKind == .boulder }
    var reportKind: ReportKind? { ReportKind(rawValue: kind) }

    var kindWords: String {
        switch reportKind {
        case .comment: "Comment"
        case .betaVideo: "Beta video"
        case .boulder: "Boulder"
        case .disputeMessage: "Grade discussion message"
        default: kind
        }
    }

    /// The reason as the report sheet names it; an unknown one as the instance sent it.
    var reasonWords: String {
        ReportReason(rawValue: reason)?.label ?? reason
    }

    /// What the button that acts on it does.
    var removeLabel: String {
        switch reportKind {
        case .boulder: "Take it down"
        case .betaVideo: "Delete video"
        default: "Delete comment"
        }
    }

    /// Asked before it is done.
    var removeQuestion: String {
        switch reportKind {
        case .boulder: "Take this boulder down? Climbers no longer see it. What they logged on it stays."
        case .betaVideo: "Delete this video? It can't be brought back."
        default: "Delete this comment? It can't be brought back."
        }
    }
}
