import Foundation

/// The instance's own word on what a disputed grade counts as. An instance that says it sends the key, with null while
/// that is still the set grade; an older one leaves the key out, and the app averages by itself. The two must not read
/// alike, which a plain optional would do.
struct ServerCountsAs: Codable, Hashable, Sendable {
    /// A Font grade; nil while it is still the set grade.
    let grade: String?

    init(grade: String?) {
        self.grade = grade
    }

    init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        grade = value.decodeNil() ? nil : try value.decode(String.self)
    }

    func encode(to encoder: any Encoder) throws {
        var value = encoder.singleValueContainer()
        try value.encode(grade)
    }
}

extension KeyedDecodingContainer {
    /// A key that is there with null is the instance saying "still the set grade".
    func decodeIfPresent(_ type: ServerCountsAs.Type, forKey key: Key) throws -> ServerCountsAs? {
        contains(key) ? try decode(ServerCountsAs.self, forKey: key) : nil
    }
}
