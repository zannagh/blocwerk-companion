import Foundation

/// What the setter's grade picker shows of a grade, and what a pick makes of it. The grade stays the text it was opened
/// with or picked as; switching the scale changes only the label. "V2" is both 5+ and 6A, so a converted grade could not
/// be read back.
struct SetterGradeChoice {
    /// The grade the picker opened with, usually the boulder's; nil for a new one.
    var opened: String?

    /// The label of `grade` in a scale; a grade the scale does not know shows as it is.
    func label(_ grade: String?, font: Bool) -> String? {
        grade.map { (font ? GradeScale.toFont($0) : GradeScale.toV($0)) ?? $0 }
    }

    /// The grade after picking `label` while `grade` is set: the grade itself when it already reads so, the opened one
    /// when that does, else the label as picked.
    func picking(_ label: String?, over grade: String?, font: Bool) -> String? {
        guard let label else {
            return nil
        }
        return [grade, opened].compactMap(\.self).first { self.label($0, font: font) == label } ?? label
    }
}
