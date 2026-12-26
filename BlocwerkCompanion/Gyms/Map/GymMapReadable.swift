/// An entry of a list that may be left out: one that cannot be read is nil instead of failing the list.
struct GymMapReadable<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: any Decoder) throws {
        value = try? Value(from: decoder)
    }
}

extension KeyedDecodingContainer {
    /// The entries that can be read; none when the list is missing, null or no list.
    func readable<Value: Decodable>(_ key: Key) -> [Value] {
        let entries = try? decode([GymMapReadable<Value>?].self, forKey: key)
        return entries?.compactMap { $0?.value } ?? []
    }
}
