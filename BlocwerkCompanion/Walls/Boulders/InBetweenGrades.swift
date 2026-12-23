import Foundation

/// The grades between two neighbours of the scale, for walls that allow them: "6B+/6C", or "V4+/5" on the V scale (the
/// server's `InBetweenGrades`). Made from `GradeScale.grades`, so there is no second list.
enum InBetweenGrades {
    // `v` is nil where both neighbours share a V grade (5+ and 6A are both V2): the V scale has nothing in between there.
    private static let steps: [(v: String?, font: String, lower: Int)] = GradeScale.grades.indices.dropLast().map { index in
        let lower = GradeScale.grades[index]
        let upper = GradeScale.grades[index + 1]
        return (lower.v == upper.v ? nil : "\(lower.v)/\(upper.v.dropFirst())", "\(lower.font)/\(upper.font)", index)
    }

    /// The V scale with its in-between grades, easiest first.
    static let vLadder: [String] = {
        var seen = Set<String>()
        let all = GradeScale.grades.indices.flatMap { index in
            [GradeScale.grades[index].v] + (index < steps.count ? [steps[index].v].compactMap { $0 } : [])
        }
        return all.filter { seen.insert($0).inserted }
    }()

    /// The Font scale with its in-between grades, easiest first.
    static let fontLadder: [String] = GradeScale.grades.indices.flatMap { index in
        [GradeScale.grades[index].font] + (index < steps.count ? [steps[index].font] : [])
    }

    /// The two Font grades around an in-between grade of either scale, else nil. Never V grades: "V2/3" lies between 6A
    /// and 6A+, and V2 read back would be 5+.
    static func neighbours(_ grade: String) -> (lower: String, upper: String)? {
        guard let step = steps.first(where: { $0.font == grade || $0.v == grade }) else {
            return nil
        }
        return (GradeScale.grades[step.lower].font, GradeScale.grades[step.lower + 1].font)
    }

    /// The Font name of a V in-between grade.
    static func toFont(_ vGrade: String) -> String? {
        steps.first { $0.v == vGrade }?.font
    }

    /// The V name of a Font in-between grade; "5+/6A" is "V2", which both its neighbours are.
    static func toV(_ fontGrade: String) -> String? {
        steps.first { $0.font == fontGrade }.map { $0.v ?? GradeScale.grades[$0.lower].v }
    }
}
