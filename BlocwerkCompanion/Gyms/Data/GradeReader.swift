import Foundation

/// How the reader is shown the grade of a gym's boulder: the level's name where the gym has grades of its own, or, for
/// somebody who chose their usual scale in the Profile, a plain grade. A boulder without a level reads as it always did.
struct GradeReader: Equatable, Sendable {
    var usesFont = true
    /// False once the account reads its usual scale in gyms; a visitor sees the gym's levels.
    var seesLevels = true

    /// The level as this reader has it: none for one who reads their usual scale.
    func level(_ level: BoulderLevel?) -> BoulderLevel? {
        seesLevels ? level : nil
    }

    /// What a boulder shows for its grade; nil without one.
    func shown(grade: String?, level: BoulderLevel?) -> String? {
        self.level(level)?.name ?? plain(grade: grade, level: level)
    }

    /// The same on a map's dot, which holds only the start of a long name.
    func onDot(grade: String?, level: BoulderLevel?) -> String? {
        self.level(level).map { String($0.name.prefix(3)) } ?? plain(grade: grade, level: level)
    }

    /// The grade itself: "~6B" for a boulder that has only a level's rough one, and "≥ 7B" at an open top, which says no
    /// more than from where.
    func plain(grade: String?, level: BoulderLevel?) -> String? {
        guard let grade, !grade.isEmpty else {
            return nil
        }
        let label = GradeScale.label(grade, usesFont: usesFont)
        guard let level, !level.exact else {
            return label
        }
        return level.to == nil ? "≥ \(label)" : "~\(label)"
    }

    /// What a boulder's page says about its level: "Level 3: 5 to 6A", with "hard for its level" or "soft for its level"
    /// where the boulder's own grade lies outside. Beside a plain grade only a rough one gets the range.
    func about(_ level: BoulderLevel?, grade: String?) -> String? {
        guard let level else {
            return nil
        }
        let range = GradeLevel.range(from: level.from, to: level.to, usesFont: usesFont)
        guard seesLevels else {
            return level.exact ? nil : range
        }
        return ["Level \(level.name): \(range)", level.side(of: grade).map { "\($0) for its level" }]
            .compactMap(\.self).joined(separator: " · ")
    }
}
