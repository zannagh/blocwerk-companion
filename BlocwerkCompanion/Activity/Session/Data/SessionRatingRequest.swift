import Foundation

/// `PUT /api/v1/me/activities/{id}/rating`; clearing is an explicit null.
struct SessionRatingRequest: Encodable, Equatable, Sendable {
    let rating: Int?

    private enum CodingKeys: String, CodingKey {
        case rating
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(rating, forKey: .rating)
    }
}
