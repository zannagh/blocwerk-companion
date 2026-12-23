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
        grades.first { $0.v == grade }?.font
    }

    static func toV(_ grade: String) -> String? {
        grades.first { $0.font == grade }?.v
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
