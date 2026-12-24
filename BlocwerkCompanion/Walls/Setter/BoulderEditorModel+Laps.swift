import Foundation

/// The circuit part of the setter form, as the web's `LapGradesEditor`: the boulder's grade is the one of one lap,
/// `lapGrades` are those of two and more.
extension BoulderEditorModel {
    /// The most grades beyond the first lap (20 graded laps).
    static let maxLapGrades = 19

    var inBetweenGrades: Bool {
        data?.wall.inBetweenGrades == true
    }

    /// Without a grade for one lap there is no circuit.
    var isCircuit: Bool {
        !lapGrades.isEmpty && grade?.isEmpty == false
    }

    var canAddLap: Bool {
        lapGrades.count < Self.maxLapGrades
    }

    /// Some step has an easier grade than the one before, one lap first; an unknown grade never counts as a fall.
    var lapGradesFall: Bool {
        let scores = ([grade] + lapGrades).map { GradeScoring.score($0) }
        return zip(scores, scores.dropFirst()).contains { $1 > 0 && $1 < $0 }
    }

    /// What the draft carries: nil where there is nothing to say, an empty list to remove a revised boulder's.
    var savedLapGrades: [String]? {
        if isCircuit {
            return lapGrades
        }
        return isRevise && !openedLapGrades.isEmpty ? [] : nil
    }

    /// The second lap starts with the grade of one lap as the scale spells it, or with the first Font grade where that
    /// is in no scale (the instance would refuse it), as on the web.
    func setCircuit(_ on: Bool) {
        lapGrades = on ? [grade].compactMap { $0 }.map(Self.spelled) : []
    }

    private static func spelled(_ grade: String) -> String {
        let typed = grade.trimmingCharacters(in: .whitespaces)
        return (InBetweenGrades.fontLadder + InBetweenGrades.vLadder).first { $0.caseInsensitiveCompare(typed) == .orderedSame }
            ?? GradeScale.fontGrades[0]
    }

    /// A new lap starts with the grade of the one before.
    func addLap() {
        if canAddLap, let last = lapGrades.last {
            lapGrades.append(last)
        }
    }

    func removeLastLap() {
        if lapGrades.count > 1 {
            lapGrades.removeLast()
        }
    }

    /// The grade of the lap at `index`; one just removed, whose row may be drawn once more, reads as the first lap's.
    func lapGrade(at index: Int) -> String {
        lapGrades.indices.contains(index) ? lapGrades[index] : grade ?? ""
    }

    /// The grades offered for the lap at `index`, the one it opened with among them whatever the wall allows.
    func offeredLapGrades(at index: Int) -> [String] {
        GradeScale.offered(
            usesFont: usesFont, inBetween: inBetweenGrades, keeping: [openedLapGrade(at: index), lapGrade(at: index)])
    }

    func pickLapGrade(_ label: String, at index: Int) {
        guard lapGrades.indices.contains(index) else {
            return
        }
        lapGrades[index] = SetterGradeChoice.grade(
            reading: label, usesFont: usesFont, among: [lapGrades[index], openedLapGrade(at: index)])
    }

    private func openedLapGrade(at index: Int) -> String? {
        openedLapGrades.indices.contains(index) ? openedLapGrades[index] : nil
    }
}
