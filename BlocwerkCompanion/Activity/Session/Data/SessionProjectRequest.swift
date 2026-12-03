import Foundation

/// `PUT /api/v1/me/sessions/{id}/project`; clearing is an explicit null.
struct SessionProjectRequest: Encodable, Equatable, Sendable {
    let boulderId: UUID?

    private enum CodingKeys: String, CodingKey {
        case boulderId
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(boulderId, forKey: .boulderId)
    }
}
