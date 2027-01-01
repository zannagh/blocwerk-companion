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
    var path: String? = nil
    var wallId: UUID? = nil
    var gymId: UUID? = nil
    var grade: AttentionGrade? = nil
    var answers: [String]? = nil
    var website: String? = nil
    /// A disputed grade's votes as they were when the list was read, which an answer is checked against.
    var seen: [GradeVoteCount]? = nil
    /// Of somebody who asks to join and was told the admins see it; app API 1.28.0.
    var email: String? = nil
    var emailConfirmed: Bool? = nil

    private enum CodingKeys: String, CodingKey {
        case entryId = "id"
        case kind, group, title, text, detail, time, path, wallId, gymId, grade, answers, website, email, emailConfirmed
    }

    var id: String {
        "\(kind)|\(entryId)|\(grade?.lap ?? 0)"
    }

    /// Nil for a kind this build does not know; such an entry is left out.
    var known: AttentionKind? {
        AttentionKind(rawValue: kind)
    }

    /// The wall a request to join is for; nil for any other entry.
    var joinWallId: UUID? {
        known == .accessRequest ? wallId : nil
    }

    /// The question of a disputed grade with a place to send its answer to; nil for any other entry.
    var disputedQuestion: AttentionGrade? {
        known == .disputedGrade && (gymId != nil || wallId != nil) ? grade : nil
    }
}
