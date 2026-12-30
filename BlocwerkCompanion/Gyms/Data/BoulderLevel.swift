import Foundation

/// A boulder's level in a gym with its own grades (contract 1.4.0). The instance sends it only while they are on; one
/// older than that never does, and everything here stays as it was.
struct BoulderLevel: Codable, Hashable, Sendable {
    let id: UUID
    /// What the gym calls it; shown instead of the grade.
    let name: String
    /// The easiest grade of its range, whole Font.
    let from: String
    /// The hardest; nil for a top level that is open.
    let to: String?
    /// Whether the boulder's grade is its own, else only the level's rough one, which is never shown as the boulder's.
    let exact: Bool

    /// What a boulder shows for its grade: the level's name where the gym grades by levels, else the grade in the
    /// reader's scale; nil without either.
    static func shown(grade: String?, level: BoulderLevel?, usesFont: Bool) -> String? {
        level?.name ?? grade.flatMap { $0.isEmpty ? nil : GradeScale.label($0, usesFont: usesFont) }
    }

    /// The same on a map's dot, which holds only the start of a long name.
    static func onDot(grade: String?, level: BoulderLevel?, usesFont: Bool) -> String? {
        level.map { String($0.name.prefix(3)) } ?? shown(grade: grade, level: nil, usesFont: usesFont)
    }

    /// "Level 3: 5 to 6A", with "hard for its level" or "soft for its level" where the boulder's own grade lies outside.
    func text(grade: String?, usesFont: Bool) -> String {
        let range = GradeLevel.range(from: from, to: to, usesFont: usesFont)
        return ["Level \(name): \(range)", side(of: grade).map { "\($0) for its level" }]
            .compactMap(\.self).joined(separator: " · ")
    }

    /// As the instance counts it: a grade in between from its middle.
    func side(of grade: String?) -> String? {
        guard exact, let grade, let at = Self.place(grade), let low = Self.place(from) else {
            return nil
        }
        if at < low {
            return "soft"
        }
        return to.flatMap(Self.place).map { at > $0 ? "hard" : nil } ?? nil
    }

    private static func place(_ grade: String) -> Double? {
        let places = GradeScale.filedUnder(grade, usesFont: true).compactMap(GradeScale.fontGrades.firstIndex(of:))
        return places.isEmpty ? nil : Double(places.reduce(0, +)) / Double(places.count)
    }
}
