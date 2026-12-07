import Foundation

/// The style tags, as the server's `BoulderStyle` flags and `BoulderStyles` labels, in its display order.
enum BoulderStyleFlags {
    static let all: [BoulderStyleOption] = [
        BoulderStyleOption(flag: 64, label: "Warmup", icon: "style-warmup", description: "Easy, flowing climbing to get going"),
        BoulderStyleOption(flag: 1, label: "Tension", icon: "style-tension", description: "Staying tight between holds: compression and lock-offs"),
        BoulderStyleOption(flag: 2, label: "Dynamic", icon: "style-dynamic", description: "Dynos and swings"),
        BoulderStyleOption(flag: 4, label: "Funky", icon: "style-funky", description: "Unusual, coordination-heavy movement"),
        BoulderStyleOption(flag: 8, label: "Endurance", icon: "style-endurance", description: "Long or pumpy"),
        BoulderStyleOption(flag: 16, label: "Power", icon: "style-power", description: "Few, hard moves"),
        BoulderStyleOption(flag: 32, label: "Technical", icon: "style-technical", description: "Footwork and precision"),
        BoulderStyleOption(flag: 128, label: "Reachy", icon: "style-reachy", description: "Long moves that need a long wingspan"),
        BoulderStyleOption(flag: 256, label: "Flexy", icon: "style-flexy", description: "High steps and wide positions that need good flexibility"),
    ]

    /// The flags of the styles a document names (case-insensitive; unknown names are ignored).
    static func value(of names: [String]) -> Int {
        let wanted = Set(names.map { $0.lowercased() })
        return all.filter { wanted.contains($0.label.lowercased()) }.reduce(0) { $0 | $1.flag }
    }
}
