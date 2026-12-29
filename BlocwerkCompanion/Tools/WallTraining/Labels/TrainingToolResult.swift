import Foundation

/// A merge or split of training labels: the wall tools' answer, and the labels' stamp after it.
struct TrainingToolResult: Decodable, Equatable, Sendable {
    let result: HoldToolResult
    let stamp: Int

    private enum CodingKeys: String, CodingKey {
        case stamp
    }

    init(from decoder: any Decoder) throws {
        result = try HoldToolResult(from: decoder)
        stamp = try decoder.container(keyedBy: CodingKeys.self).decode(Int.self, forKey: .stamp)
    }
}
