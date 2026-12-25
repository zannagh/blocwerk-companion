import Foundation

/// A hold's pockets, and whether the answer had their key at all: an instance before blocwerk 1.17.0 leaves it out, and
/// such an instance takes no pull direction, squeeze axis or taken-back mark.
@propertyWrapper
struct SaidHoles: Decodable, Equatable, Sendable {
    var wrappedValue: [[DocumentPoint]]?
    private var isSaid = true

    init(wrappedValue: [[DocumentPoint]]?) {
        self.wrappedValue = wrappedValue
    }

    /// The key was not there.
    static var unsaid: SaidHoles {
        var holes = SaidHoles(wrappedValue: nil)
        holes.isSaid = false
        return holes
    }

    /// Whether the key was there, also with null. A hold made here says yes.
    var projectedValue: Bool {
        isSaid
    }
}

extension KeyedDecodingContainer {
    /// Used by the decoding the compiler writes: it tells a missing key from a null one.
    func decode(_ type: SaidHoles.Type, forKey key: Key) throws -> SaidHoles {
        contains(key) ? SaidHoles(wrappedValue: try decodeIfPresent([[DocumentPoint]].self, forKey: key)) : .unsaid
    }
}
