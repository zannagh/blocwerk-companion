import Foundation

/// The body of `POST /api/v1/reports`.
struct ReportBody: Encodable, Sendable {
    let kind: String
    let targetId: UUID
    let wallId: UUID?
    let reason: String
    let note: String?

    /// The note is trimmed and cut to the instance's 500 characters; an empty one is left out.
    init(_ target: ReportTarget, reason: ReportReason, note: String) {
        kind = target.kind.rawValue
        targetId = target.targetId
        wallId = target.wallId
        self.reason = reason.rawValue
        let trimmed = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.noteLimit))
        self.note = trimmed.isEmpty ? nil : trimmed
    }

    static let noteLimit = 500
}
