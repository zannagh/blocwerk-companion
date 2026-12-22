import Foundation

/// The profile's `timeZone` field, in which the instance counts the person's days. A missing field means an instance
/// that knows only UTC days (`unsupported`); `null` means no device has reported one yet, and days are UTC days too.
enum ProfileTimeZone: Hashable, Sendable, Codable {
    case unsupported
    case unreported
    case known(String)

    init(_ name: String?) {
        self = name.map(ProfileTimeZone.known) ?? .unreported
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(container.decodeNil() ? nil : try container.decode(String.self))
    }

    var zone: TimeZone {
        if case .known(let name) = self {
            return TimeZone(identifier: name) ?? .gmt
        }
        return .gmt
    }

    /// What this phone should report: its own zone where the instance keeps one and has another.
    func missing(from phone: TimeZone) -> String? {
        self == .unsupported || self == .known(phone.identifier) ? nil : phone.identifier
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        if case .known(let name) = self {
            try container.encode(name)
        } else {
            try container.encodeNil()
        }
    }
}

/// The synthesized `Codable` of `MeProfile` picks these up: they keep "no field" apart from `null`.
extension KeyedDecodingContainer {
    func decode(_ type: ProfileTimeZone.Type, forKey key: Key) throws -> ProfileTimeZone {
        guard contains(key) else {
            return .unsupported
        }
        return ProfileTimeZone(try decodeIfPresent(String.self, forKey: key))
    }
}

extension KeyedEncodingContainer {
    mutating func encode(_ value: ProfileTimeZone, forKey key: Key) throws {
        switch value {
        case .unsupported: return
        case .unreported: try encodeNil(forKey: key)
        case .known(let name): try encode(name, forKey: key)
        }
    }
}
