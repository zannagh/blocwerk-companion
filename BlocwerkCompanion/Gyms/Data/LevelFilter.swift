import Foundation

/// Filtering by a gym's own grades. A bound is then `level:<id>` where it is a grade otherwise, as the instance keeps it.
enum LevelFilter {
    static let mark = "level:"

    static func value(_ level: BoulderLevel) -> String {
        mark + WallPaths.id(level.id)
    }

    /// A kept bound as this app writes it: a level's id may come in capitals.
    static func read(_ bound: String?) -> String? {
        bound.map { $0.hasPrefix(mark) ? $0.lowercased() : $0 }
    }

    /// The levels among these, each once, the easiest first: each level starts higher than the one before. Empty where
    /// the gym grades by Font and V.
    static func there(_ levels: [BoulderLevel?]) -> [BoulderLevel] {
        var byId: [UUID: BoulderLevel] = [:]
        for level in levels.compactMap(\.self) {
            byId[level.id] = level
        }
        return byId.values.sorted { a, b in
            let (x, y) = (place(a), place(b))
            return x != y ? x < y : a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }

    /// What a picker and a sentence call each bound.
    static func names(_ levels: [BoulderLevel]) -> [String: String] {
        Dictionary(levels.map { (value($0), $0.name) }, uniquingKeysWith: { first, _ in first })
    }

    private static func place(_ level: BoulderLevel) -> Int {
        GradeScale.fontGrades.firstIndex(of: level.from) ?? 0
    }
}
