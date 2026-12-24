import Foundation

/// The mark on a disputed grade: a bubble on the grade label, and the one sentence a screen reader reads instead.
struct GradeMark: Hashable, Sendable {
    /// "6C?", or "?".
    let bubble: String
    /// The label and its bubble as one sentence.
    let spoken: String

    /// The mark on one grade; `countsAs` is nil when what it counts as reads like the set grade.
    static func exact(_ shown: String, countsAs: String?) -> GradeMark {
        guard let countsAs else {
            return GradeMark(bubble: "?", spoken: "Grade \(shown), disputed, still counts as \(shown)")
        }
        return GradeMark(bubble: "\(countsAs)?", spoken: "Grade \(shown), disputed, counts as about \(countsAs) for now")
    }

    /// The mark on a label that stands for several grades: a circuit's, or a parent's with its variants.
    static func oneOfSeveral(_ shown: String) -> GradeMark {
        GradeMark(
            bubble: "?", spoken: "Grade \(shown.replacingOccurrences(of: "–", with: " to ")), one of its grades is disputed")
    }
}
