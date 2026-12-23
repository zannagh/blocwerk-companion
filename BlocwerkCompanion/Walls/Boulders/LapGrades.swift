import Foundation

/// The grades of a circuit, as the web's `LapGrades`: a boulder climbed in laps, with a grade per number of laps.
/// The boulder's own grade is the one of one lap; its lap grades are those of two, three and more laps.
enum LapGrades {
    /// The most laps one log entry can carry.
    static let maxLoggedLaps = 99

    static func isCircuit(_ lapGrades: [String]?) -> Bool {
        lapGrades?.isEmpty == false
    }

    /// The grade `laps` finished laps count at; more laps than graded count at the last graded number.
    static func grade(_ grade: String?, lapGrades: [String]?, laps: Int) -> String? {
        guard let lapGrades, !lapGrades.isEmpty, laps > 1 else {
            return grade
        }
        return lapGrades[min(laps - 2, lapGrades.count - 1)]
    }

    /// What a short label shows: a circuit's range ("5–6B"), else the grade itself.
    static func label(_ grade: String?, lapGrades: [String]?) -> String? {
        guard let lapGrades, !lapGrades.isEmpty else {
            return grade
        }
        return BoulderFamilies.gradeRange([grade] + lapGrades)
    }

    /// "1 lap", "2 laps".
    static func count(_ laps: Int) -> String {
        laps == 1 ? "1 lap" : "\(laps) laps"
    }

    /// A choice of the lap picker: "2 laps · 6A".
    static func choice(_ laps: Int, grade: String?, lapGrades: [String]?) -> String {
        guard let counted = self.grade(grade, lapGrades: lapGrades, laps: laps), !counted.isEmpty else {
            return count(laps)
        }
        return "\(count(laps)) · \(counted)"
    }

    /// The laps to log with a go: only a send or flash on a circuit carries them.
    static func logged(_ picked: Int, type: AscentType, lapGrades: [String]?) -> Int? {
        isCircuit(lapGrades) && type != .attempt ? picked : nil
    }
}
