import Foundation

/// The V and Font grades side by side, as the server's `GradeScale`.
enum GradeScale {
    static let grades: [(v: String, font: String)] = [
        ("VB", "3"), ("V0-", "3+"), ("V0", "4"), ("V0+", "4+"), ("V1", "5"), ("V2", "5+"), ("V2", "6A"),
        ("V3", "6A+"), ("V4-", "6B"), ("V4+", "6B+"), ("V5", "6C"), ("V5+", "6C+"), ("V6", "7A"), ("V7", "7A+"),
        ("V8", "7B"), ("V8+", "7B+"), ("V9", "7C"), ("V10", "7C+"), ("V11", "8A"), ("V12", "8A+"), ("V13", "8B"),
        ("V14", "8B+"), ("V15", "8C"),
    ]

    static let vGrades = unique(grades.map(\.v))
    static let fontGrades = unique(grades.map(\.font))

    static func toFont(_ grade: String) -> String? {
        grades.first { $0.v == grade }?.font ?? InBetweenGrades.toFont(grade)
    }

    static func toV(_ grade: String) -> String? {
        grades.first { $0.font == grade }?.v ?? InBetweenGrades.toV(grade)
    }

    /// The hardest Font grade a label stands for, for the upper end of a range: "V2" is 5+ and 6A, so 6A.
    static func hardestFont(_ grade: String) -> String {
        grades.last { $0.v == grade }?.font ?? toFont(grade) ?? grade
    }

    /// Which scale a grade is written in: true for Font, false for the V scale, nil when neither has it. An in-between
    /// grade belongs to its neighbours' scale.
    static func isFont(_ grade: String) -> Bool? {
        if InBetweenGrades.neighbours(grade) != nil {
            return !grade.hasPrefix("V")
        }
        if fontGrades.contains(grade) {
            return true
        }
        return vGrades.contains(grade) ? false : nil
    }

    /// The scale a range is written in, by the first bound that has one. Bounds that were kept say it themselves: on the
    /// other scale the menus would not know them and stay empty.
    static func isFont(min: String?, max: String?) -> Bool? {
        [min, max].compactMap { $0.flatMap { isFont($0) } }.first
    }

    /// What a picker offers: the whole grades of a scale, on a wall that allows them with the in-between ones. The
    /// grades in `keeping` (the one the picker opened with) are offered whatever the wall allows.
    static func offered(usesFont: Bool, inBetween: Bool, keeping: [String?] = []) -> [String] {
        var offered = usesFont ? fontGrades : vGrades
        if inBetween {
            offered = usesFont ? InBetweenGrades.fontLadder : InBetweenGrades.vLadder
        }
        for grade in keeping.compactMap({ $0 }).map({ label($0, usesFont: usesFont) }) where !offered.contains(grade) {
            let score = GradeScoring.score(grade)
            offered.insert(grade, at: offered.firstIndex { GradeScoring.score($0) > score } ?? offered.endIndex)
        }
        return offered
    }

    /// What a gym's filters find a grade by, as shown: the grade itself, or for one in between both its neighbours.
    static func filedUnder(_ grade: String, usesFont: Bool) -> [String] {
        let ends = InBetweenGrades.neighbours(grade).map { [$0.lower, $0.upper] } ?? [grade]
        return ends.map { label($0, usesFont: usesFont) }
    }

    /// The grade in the scale asked for; one that scale does not know stays as it is.
    static func label(_ grade: String, usesFont: Bool) -> String {
        (usesFont ? toFont(grade) : toV(grade)) ?? grade
    }

    private static func unique(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }
}
