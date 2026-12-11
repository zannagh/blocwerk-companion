import Foundation

/// Body of `PUT /api/v1/walls/{w}/linked-hold-winner`; a nil panel goes back to the default.
struct LinkedHoldWinnerChoice: Encodable, Hashable, Sendable {
    let panel: LinkedHoldCell?

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        // Sent as null, not left out: the instance reads a missing panel the same, but null says it on the wire.
        try container.encode(panel, forKey: .panel)
    }

    enum CodingKeys: String, CodingKey {
        case panel
    }
}
