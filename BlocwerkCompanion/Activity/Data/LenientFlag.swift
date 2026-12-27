import Foundation

/// A yes/no the instance may send in an odd shape: that reads as no answer, never as a page that fails to load.
struct LenientFlag: Codable, Hashable, Sendable {
    let value: Bool?

    init(_ value: Bool?) {
        self.value = value
    }

    init(from decoder: any Decoder) throws {
        value = try? decoder.singleValueContainer().decode(Bool.self)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}
