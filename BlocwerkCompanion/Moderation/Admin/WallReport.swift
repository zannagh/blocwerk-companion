import Foundation

/// One report in a wall's queue (`GET /api/v1/walls/{w}/reports`), without who sent it: wall admins never see that.
struct WallReport: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let wallId: UUID
    let kind: String
    let targetId: UUID
    let targetUserId: UUID?
    let targetUserName: String?
    let reason: String
    let note: String?
    /// The text or name as it was when reported, so the report reads the same after an edit or a removal.
    let snapshot: String?
    /// `Open`, `Removed` or `Dismissed`.
    let status: String
    let createdAt: Date
    let handledAt: Date?

    var isOpen: Bool {
        status == "Open"
    }

    var reportKind: ReportKind? {
        ReportKind(rawValue: kind)
    }

    /// The reason as the report sheet names it; an unknown one as the instance sent it.
    var reasonLabel: String {
        ReportReason(rawValue: reason)?.label ?? reason
    }

    /// "Remove" deletes a comment, clip or photo; for a boulder or a person it only marks the report handled. A request
    /// to join is declined by it (`removeLabel`).
    var removesContent: Bool {
        reportKind?.hidesWhenReported ?? false
    }

    /// What the button that acts on the report is called.
    var removeLabel: String {
        if reportKind == .accessRequest {
            return "Decline request"
        }
        return removesContent ? "Remove" : "Mark handled"
    }

    /// What is asked before it.
    var removeQuestion: String {
        if reportKind == .accessRequest {
            return "Decline this request to join, if it still waits?"
        }
        return removesContent
            ? "Delete this \(reportKind?.noun ?? "item") for everyone?"
            : "Mark this report handled? Nothing is deleted: change the boulder or remove the member yourself."
    }
}
