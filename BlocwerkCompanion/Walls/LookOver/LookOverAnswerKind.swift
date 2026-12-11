import Foundation

/// An answer to a look-over finding (the server's `LookOverAnswer`, read as its number, sent by name).
enum LookOverAnswerKind: Int, Codable, Sendable {
    case settle = 0
    case differentHold = 1
    case removeHold = 2
    case useNewHold = 3
    case reassign = 4
    case moved = 5
    case addHold = 6
    case unlink = 7
    case confirmMove = 8
    case other = -1

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let number = try? container.decode(Int.self) {
            self = LookOverAnswerKind(rawValue: number) ?? .other
        } else {
            self = Self.named[try container.decode(String.self)] ?? .other
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(name)
    }

    private static let named: [String: LookOverAnswerKind] = [
        "Settle": .settle, "DifferentHold": .differentHold, "RemoveHold": .removeHold, "UseNewHold": .useNewHold,
        "Reassign": .reassign, "Moved": .moved, "AddHold": .addHold, "Unlink": .unlink, "ConfirmMove": .confirmMove,
    ]

    /// The name the server reads.
    var name: String {
        Self.named.first { $0.value == self }?.key ?? "Other"
    }

    /// The buttons in the web card's order; "It is this hold" and "It is here" need the photo and stay on the web.
    static let buttonOrder: [LookOverAnswerKind] = [.settle, .addHold, .unlink, .confirmMove, .differentHold, .useNewHold, .removeHold]

    /// Asked before it is done: it changes the wall or marks boulders.
    var asksFirst: Bool {
        self == .confirmMove || self == .differentHold || self == .useNewHold || self == .removeHold
    }
}
