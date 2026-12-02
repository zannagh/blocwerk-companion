import Foundation

/// `PUT /api/v1/me/activities/{id}/effort`: sets the rating (1 to 10), or clears it with `{"effort": null}`.
/// The answer's body is not read. An instance without the route answers 404.
struct ActivityEffortRequest: Encodable, Equatable, Sendable {
    let effort: Int?

    private enum CodingKeys: String, CodingKey {
        case effort
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        // Written even when nil: clearing is an explicit null.
        try container.encode(effort, forKey: .effort)
    }
}

extension ActivityPaths {
    static func effort(_ id: UUID) -> String {
        "\(activity(id))/effort"
    }
}
