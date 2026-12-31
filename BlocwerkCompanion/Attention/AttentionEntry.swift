import Foundation

/// One thing that waits for the person, as `GET /api/v1/me/attention` sends it.
struct AttentionEntry: Codable, Equatable, Sendable, Identifiable {
    let kind: String
    let group: String
    /// The request, report, update, product, gym or boulder.
    let entryId: UUID
    let title: String
    var text: String? = nil
    var detail: String? = nil
    let time: Date
    /// The website page that shows it.
    let path: String
    var wallId: UUID? = nil
    var gymId: UUID? = nil
    var grade: AttentionGrade? = nil
    var answers: [String] = []
    var website: String? = nil

    private enum CodingKeys: String, CodingKey {
        case entryId = "id"
        case kind, group, title, text, detail, time, path, wallId, gymId, grade, answers, website
    }

    var id: String {
        "\(kind)|\(entryId)|\(grade?.lap ?? 0)"
    }

    /// Nil for a kind this build does not know; such an entry is left out.
    var known: AttentionKind? {
        AttentionKind(rawValue: kind)
    }
}
