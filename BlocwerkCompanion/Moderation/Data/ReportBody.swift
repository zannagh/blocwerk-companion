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
        let trimmed = Self.clipped(note.trimmingCharacters(in: .whitespacesAndNewlines))
        self.note = trimmed.isEmpty ? nil : trimmed
    }

    /// The instance's limit, counted as it counts: in UTF-16 code units.
    static let noteLimit = 500

    static func length(_ text: String) -> Int {
        text.utf16.count
    }

    /// `text` cut to the limit at a whole character, so an emoji is never split.
    static func clipped(_ text: String) -> String {
        guard length(text) > noteLimit else {
            return text
        }
        var kept = ""
        for character in text {
            guard length(kept) + character.utf16.count <= noteLimit else {
                break
            }
            kept.append(character)
        }
        return kept
    }
}
