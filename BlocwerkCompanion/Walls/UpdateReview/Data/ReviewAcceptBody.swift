import Foundation

/// `POST …/review/accept`: every unanswered item of a group (of one panel, when given) takes its suggested answer.
struct ReviewAcceptBody: Encodable, Sendable {
    let group: ReviewGroup
    let panelId: UUID?

    private enum CodingKeys: String, CodingKey {
        case group, panelId
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(group.rawValue, forKey: .group)
        try c.encode(panelId, forKey: .panelId)
    }
}
