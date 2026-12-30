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

    /// What of a bound stays when the reader's scale changes: a level, which is not named in either.
    static func kept(_ bound: String?) -> String? {
        bound.flatMap { $0.hasPrefix(mark) ? $0 : nil }
    }

    /// The same bound as the offered one of its name writes it; itself where it is no level there.
    static func merged(_ bound: String?, in levels: [BoulderLevel]) -> String? {
        let name = levels.first { value($0) == bound }?.name
        return offered(levels).first { $0.name == name }.map(value) ?? bound
    }

    /// One level of each name, the easiest first.
    static func offered(_ levels: [BoulderLevel]) -> [BoulderLevel] {
        var seen: Set<String> = []
        return levels.filter { seen.insert($0.name).inserted }
    }

    /// Where each level stands in the order of names: two of one name stand in the same place.
    static func scale(_ levels: [BoulderLevel]) -> [String: Int] {
        let places = Dictionary(uniqueKeysWithValues: offered(levels).enumerated().map { ($0.element.name, $0.offset) })
        return Dictionary(levels.map { (value($0), places[$0.name] ?? 0) }, uniquingKeysWith: { first, _ in first })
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
            if x != y {
                return x < y
            }
            let names = a.name.localizedStandardCompare(b.name)
            return names != .orderedSame ? names == .orderedAscending : a.id.uuidString < b.id.uuidString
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
