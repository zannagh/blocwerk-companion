import Foundation

/// The boulder hold types, as the server's `BoulderHoldType` flags and `BoulderHoldTypes` labels, in its display order.
/// The five grips can be read from the holds; the two hooks only a person sets.
enum BoulderHoldTypeFlags {
    static let all: [BoulderStyleOption] = [
        BoulderStyleOption(flag: 1, label: "Jug", icon: "hold-jug", description: "Large, easy to grip"),
        BoulderStyleOption(flag: 2, label: "Crimp", icon: "hold-crimp", description: "Small edges held with the fingertips"),
        BoulderStyleOption(flag: 4, label: "Pinch", icon: "hold-pinch", description: "Squeezed between thumb and fingers"),
        BoulderStyleOption(flag: 8, label: "Sloper", icon: "hold-sloper", description: "Rounded, held by friction"),
        BoulderStyleOption(flag: 16, label: "Pocket", icon: "hold-pocket", description: "Hollows for one or more fingers"),
        BoulderStyleOption(flag: 32, label: "Heel hook", icon: "hold-heelhook", description: "Pulling with the heel on a hold"),
        BoulderStyleOption(flag: 64, label: "Toe hook", icon: "hold-toehook", description: "Pulling with the top of the toes under a hold"),
    ]

    /// The labels of the set flags, in the pickers' order (what a revise sends).
    static func labels(of flags: Int) -> [String] {
        all.filter { flags & $0.flag != 0 }.map(\.label)
    }

    /// The flags a document names: labels or slugs, any case ("Heel hook", "heel-hook", "HeelHook").
    static func value(of names: [String]) -> Int {
        let wanted = Set(names.map(key))
        return all.filter { wanted.contains(key($0.label)) }.reduce(0) { $0 | $1.flag }
    }

    /// The grip a hold's hand type names, or 0 for none.
    static func grip(ofHand hand: String?) -> Int {
        guard let hand else {
            return 0
        }
        return all.prefix(5).first { key($0.label) == key(hand) }?.flag ?? 0
    }

    private static func key(_ name: String) -> String {
        name.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
    }
}
