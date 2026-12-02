import Foundation

/// An activity's effort rating as the instance sends it, in the `effort` field of the activity list and detail.
/// Together with `ActivityEffortRequest` this is all the app assumes about the wire shape.
///
/// A missing field means an instance without effort ratings (`unsupported`: the app shows nothing); `null` means
/// not rated yet. A number outside the scale reads as not rated.
enum ActivityEffort: Hashable, Sendable, Codable {
    case unsupported
    case unrated
    case rated(Int)

    init(rating: Int?) {
        self = rating.flatMap { EffortScale.range.contains($0) ? .rated($0) : nil } ?? .unrated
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

/// The synthesized `Codable` of the activity types picks these up: they keep "no field" apart from `null`.
extension KeyedDecodingContainer {
    func decode(_ type: ActivityEffort.Type, forKey key: Key) throws -> ActivityEffort {
        guard contains(key) else {
            return .unsupported
        }
        return ActivityEffort(rating: try decodeIfPresent(Int.self, forKey: key))
    }
}

extension KeyedEncodingContainer {
    mutating func encode(_ value: ActivityEffort, forKey key: Key) throws {
        switch value {
        case .unsupported: return
        case .unrated: try encodeNil(forKey: key)
        case .rated(let rating): try encode(rating, forKey: key)
        }
    }
}
