import Foundation

/// The filter left on a gym's map, as the instance keeps it for the reader: `{ colors, from, to, like }`. `like` is a
/// style's slug. The same shape is kept on this iPhone for an instance without the routes.
struct GymFilterMemory: Codable, Equatable, Sendable {
    var colors: [String] = []
    var from: String?
    var to: String?
    var like: String?

    init(colors: [String] = [], from: String? = nil, to: String? = nil, like: String? = nil) {
        self.colors = colors
        self.from = from
        self.to = to
        self.like = like
    }

    /// A key the instance leaves out reads as nothing filtered by it.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        colors = try values.decodeIfPresent([String].self, forKey: .colors) ?? []
        from = try values.decodeIfPresent(String.self, forKey: .from)
        to = try values.decodeIfPresent(String.self, forKey: .to)
        like = try values.decodeIfPresent(String.self, forKey: .like)
    }

    var isEmpty: Bool { colors.isEmpty && from == nil && to == nil && like == nil }
}
