import Foundation

/// Narrows a section's boulders by hold colour and grade. It goes by what the rows show: "V5" to "V5" takes every Font
/// grade that reads as V5.
struct SectionFilter: Equatable, Sendable {
    var color: String?
    /// The easiest and the hardest grade, in the scale shown.
    var from: String?
    var to: String?

    /// The colours there, in the order of the palette.
    static func colors(of boulders: [SectionBoulder]) -> [String] {
        SectionColor.keys.filter { key in boulders.contains { $0.holdColor == key } }
    }

    /// The grades there, the easiest first.
    static func grades(of boulders: [SectionBoulder], usesFont: Bool) -> [String] {
        let there = Set(boulders.compactMap(\.grade).map { GradeScale.label($0, usesFont: usesFont) })
        return (usesFont ? GradeScale.fontGrades : GradeScale.vGrades).filter(there.contains)
    }

    func matches(in boulders: [SectionBoulder], usesFont: Bool) -> [SectionBoulder] {
        let scale = usesFont ? GradeScale.fontGrades : GradeScale.vGrades
        let low = from.flatMap(scale.firstIndex(of:))
        let high = to.flatMap(scale.firstIndex(of:))
        return boulders.filter { boulder in
            guard color == nil || boulder.holdColor == color else {
                return false
            }
            if low == nil, high == nil {
                return true
            }
            guard let place = boulder.grade.flatMap({ scale.firstIndex(of: GradeScale.label($0, usesFont: usesFont)) }) else {
                return false
            }
            return place >= low ?? 0 && place <= high ?? scale.count
        }
    }
}
