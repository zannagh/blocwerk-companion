import Foundation

/// Narrows a section's boulders by hold colour and grade. It goes by what the rows show: "V5" to "V5" takes every Font
/// grade that reads as V5.
struct SectionFilter: Equatable, Sendable {
    var color: String?
    /// The easiest and the hardest grade, in the scale shown.
    var from: String?
    var to: String?
    /// One style or hold type, by the gym's word or a vote.
    var like: SectionTag?

    /// The colours there, in the order of the palette.
    static func colors(of boulders: [SectionBoulder]) -> [String] {
        SectionColor.keys.filter { key in boulders.contains { $0.holdColor == key } }
    }

    /// The bounds there, the easiest first: the gym's levels where it has its own grades, else the grades.
    static func grades(of boulders: [SectionBoulder], usesFont: Bool) -> [String] {
        let levels = LevelFilter.there(boulders.map(\.level))
        if !levels.isEmpty {
            return levels.map(LevelFilter.value)
        }
        let there = Set(boulders.compactMap(\.grade).flatMap { GradeScale.filedUnder($0, usesFont: usesFont) })
        return (usesFont ? GradeScale.fontGrades : GradeScale.vGrades).filter(there.contains)
    }

    /// The styles and hold types there; one is enough to filter by.
    static func tags(of boulders: [SectionBoulder]) -> [SectionTag] {
        SectionTag.offered(boulders.map(\.tags))
    }

    /// Drops what the card offers no more once the boulders were read again: nothing would switch it off.
    mutating func dropGone(from boulders: [SectionBoulder]) {
        func offered(_ values: [String], _ value: String) -> Bool {
            values.count > 1 && values.contains(value)
        }
        let scales = [true, false].map { Self.grades(of: boulders, usesFont: $0) }
        like = like.flatMap { Self.tags(of: boulders).contains($0) ? $0 : nil }
        color = color.flatMap { offered(Self.colors(of: boulders), $0) ? $0 : nil }
        from = from.flatMap { bound in scales.contains { offered($0, bound) } ? bound : nil }
        to = to.flatMap { bound in scales.contains { offered($0, bound) } ? bound : nil }
    }

    func matches(in boulders: [SectionBoulder], usesFont: Bool) -> [SectionBoulder] {
        let levels = LevelFilter.there(boulders.map(\.level)).map(LevelFilter.value)
        let scale = levels.isEmpty ? (usesFont ? GradeScale.fontGrades : GradeScale.vGrades) : levels
        let low = from.flatMap(scale.firstIndex(of:))
        let high = to.flatMap(scale.firstIndex(of:))
        return boulders.filter { boulder in
            guard color == nil || boulder.holdColor == color, like.map({ boulder.tags?.has($0) == true }) ?? true else {
                return false
            }
            if low == nil, high == nil {
                return true
            }
            let places = levels.isEmpty
                ? boulder.grade.map { GradeScale.filedUnder($0, usesFont: usesFont) } ?? []
                : boulder.level.map { [LevelFilter.value($0)] } ?? []
            return places.compactMap(scale.firstIndex(of:)).contains { $0 >= low ?? 0 && $0 <= high ?? scale.count }
        }
    }
}
