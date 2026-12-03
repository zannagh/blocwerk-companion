import Foundation

/// An activity's `sessionRating` field (1 to 5), read like `ActivityEffort`: a missing field means an instance without
/// session ratings, `null` means not rated.
enum SessionRating: Hashable, Sendable, Codable {
    case unsupported
    case unrated
    case rated(Int)

    static let range = 1...5

    init(rating: Int?) {
        self = rating.flatMap { Self.range.contains($0) ? .rated($0) : nil } ?? .unrated
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(rating: container.decodeNil() ? nil : try container.decode(Int.self))
    }

    var rating: Int? {
        if case .rated(let value) = self {
            return value
        }
        return nil
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        if let rating {
            try container.encode(rating)
        } else {
            try container.encodeNil()
        }
    }
}

extension KeyedDecodingContainer {
    func decode(_ type: SessionRating.Type, forKey key: Key) throws -> SessionRating {
        guard contains(key) else {
            return .unsupported
        }
        return SessionRating(rating: try decodeIfPresent(Int.self, forKey: key))
    }
}

extension KeyedEncodingContainer {
    mutating func encode(_ value: SessionRating, forKey key: Key) throws {
        switch value {
        case .unsupported: return
        case .unrated: try encodeNil(forKey: key)
        case .rated(let rating): try encode(rating, forKey: key)
        }
    }
}
