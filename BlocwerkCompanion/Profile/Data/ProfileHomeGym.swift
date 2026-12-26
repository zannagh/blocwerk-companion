import Foundation

/// The profile's `homeGymId`. A missing field means an instance on which only a wall can be home (`unsupported`): it refuses
/// a patch with that field. `null` means that no gym is home.
enum ProfileHomeGym: Hashable, Sendable, Codable {
    case unsupported
    case none
    case gym(UUID)

    init(_ id: UUID?) {
        self = id.map(ProfileHomeGym.gym) ?? .none
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(container.decodeNil() ? nil : try container.decode(UUID.self))
    }

    var id: UUID? {
        if case .gym(let id) = self {
            return id
        }
        return nil
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        if let id {
            try container.encode(id)
        } else {
            try container.encodeNil()
        }
    }
}

/// The synthesized `Codable` of `MeProfile` picks these up: they keep "no field" apart from `null`.
extension KeyedDecodingContainer {
    func decode(_ type: ProfileHomeGym.Type, forKey key: Key) throws -> ProfileHomeGym {
        contains(key) ? ProfileHomeGym(try decodeIfPresent(UUID.self, forKey: key)) : .unsupported
    }
}

extension KeyedEncodingContainer {
    mutating func encode(_ value: ProfileHomeGym, forKey key: Key) throws {
        switch value {
        case .unsupported: return
        case .none: try encodeNil(forKey: key)
        case .gym(let id): try encode(id, forKey: key)
        }
    }
}
