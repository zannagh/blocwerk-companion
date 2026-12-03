import Foundation

/// A session's `project` field. A missing field means an instance without session projects (`unsupported`: the app
/// shows nothing); `null` means none is set.
enum SessionProjectState: Hashable, Sendable, Codable {
    case unsupported
    case empty
    case set(SessionProject)

    init(_ project: SessionProject?) {
        self = project.map(SessionProjectState.set) ?? .empty
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(container.decodeNil() ? nil : try container.decode(SessionProject.self))
    }

    var project: SessionProject? {
        if case .set(let project) = self {
            return project
        }
        return nil
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        if let project {
            try container.encode(project)
        } else {
            try container.encodeNil()
        }
    }
}

/// The synthesized `Codable` of `ClimbingSession` picks these up: they keep "no field" apart from `null`.
extension KeyedDecodingContainer {
    func decode(_ type: SessionProjectState.Type, forKey key: Key) throws -> SessionProjectState {
        guard contains(key) else {
            return .unsupported
        }
        return SessionProjectState(try decodeIfPresent(SessionProject.self, forKey: key))
    }
}

extension KeyedEncodingContainer {
    mutating func encode(_ value: SessionProjectState, forKey key: Key) throws {
        switch value {
        case .unsupported: return
        case .empty: try encodeNil(forKey: key)
        case .set(let project): try encode(project, forKey: key)
        }
    }
}
