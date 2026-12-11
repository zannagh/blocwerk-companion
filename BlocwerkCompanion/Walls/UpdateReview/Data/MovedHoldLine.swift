import Foundation

/// A carried hold that physically moved, with its boulders (`summary.movedHolds`).
struct MovedHoldLine: Decodable, Equatable, Sendable {
    var holdName: String?
    var text: String
    var boulders: [String] = []

    private enum CodingKeys: String, CodingKey {
        case holdName, text, boulders
    }

    init(holdName: String?, text: String, boulders: [String] = []) {
        self.holdName = holdName
        self.text = text
        self.boulders = boulders
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        holdName = try c.decodeIfPresent(String.self, forKey: .holdName)
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        boulders = try c.decodeIfPresent([String].self, forKey: .boulders) ?? []
    }
}
