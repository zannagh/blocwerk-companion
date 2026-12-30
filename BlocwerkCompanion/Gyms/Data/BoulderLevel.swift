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
