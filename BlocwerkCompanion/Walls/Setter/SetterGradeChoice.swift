import Foundation

/// What the setter's grade picker and the grade pad hold: the grade and the scale it is shown in. The grade stays the
/// text it was opened with or picked as; switching the scale changes only the label. "V2" is both 5+ and 6A, so a
/// converted grade could not be read back.
struct SetterGradeChoice {
    /// The grade to send; nil for none.
    private(set) var grade: String?
    /// The scale shown: Font, or the V scale.
    var usesFont: Bool
    /// The grade the picker opened with, usually the boulder's; nil for a new one.
    private let opened: String?

    /// Opens on the scale the grade is written in, on Font without one.
    init(opened: String?) {
        self.opened = opened
        grade = opened
        usesFont = opened.flatMap(GradeScale.isFont) ?? true
    }

    /// What the picker offers: the scale shown, with `kept` (else the grade it opened with) and the grade now set
    /// whatever the wall allows.
    func offered(inBetween: Bool, kept: String?, current: String?) -> [String] {
        GradeScale.offered(usesFont: usesFont, inBetween: inBetween, keeping: [kept ?? opened, current])
    }

    /// The grade as the scale shows it; one the scale does not know shows as it is. Setting it is a pick: a label that
    /// reads as the grade now set, or as the opened one, is that grade, any other is taken as picked.
    var label: String? {
        get {
            label(of: grade)
        }
        set {
            guard let newValue else {
                grade = nil
                return
            }
            grade = Self.grade(reading: newValue, usesFont: usesFont, among: [grade, opened])
        }
    }

    /// The grade a picked label means: the first of `grades` that reads as it, else the label itself.
    static func grade(reading label: String, usesFont: Bool, among grades: [String?]) -> String {
        grades.compactMap { $0 }.first { GradeScale.label($0, usesFont: usesFont) == label } ?? label
    }

    private func label(of grade: String?) -> String? {
        grade.map { GradeScale.label($0, usesFont: usesFont) }
    }
}
