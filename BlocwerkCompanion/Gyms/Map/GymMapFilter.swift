import Foundation

/// What the map is narrowed to: any of some hold colours, an easiest and a hardest grade as shown, and one style
/// or hold type.
struct GymMapFilter: Equatable, Sendable {
    var colors: [String] = []
    var from: String?
    var to: String?
    var like: SectionTag?

    var isSet: Bool { !colors.isEmpty || from != nil || to != nil || like != nil }

    /// The grades that hang there, the easiest first, in the reader's scale.
    static func grades(of grades: [String?], usesFont: Bool) -> [String] {
        let there = Set(grades.compactMap { $0 }.flatMap { GradeScale.filedUnder($0, usesFont: usesFont) })
        return (usesFont ? GradeScale.fontGrades : GradeScale.vGrades).filter(there.contains)
    }

    mutating func toggle(_ color: String) {
        if colors.contains(color) {
            colors.removeAll { $0 == color }
        } else {
            colors.append(color)
        }
    }

    /// A hardest grade below the new easiest one comes along.
    mutating func setEasiest(_ grade: String?, in grades: [String]) {
        from = grade
        if isPast(in: grades) {
            to = grade
        }
    }

    mutating func setHardest(_ grade: String?, in grades: [String]) {
        to = grade
        if isPast(in: grades) {
            from = grade
        }
    }

    /// Drops what is offered no more: nothing would switch it off.
    mutating func dropGone(colors offered: [String], grades: [String], tags: [SectionTag] = []) {
        like = like.flatMap { tags.contains($0) ? $0 : nil }
        colors.removeAll { !offered.contains($0) }
        from = from.flatMap { grades.contains($0) ? $0 : nil }
        to = to.flatMap { grades.contains($0) ? $0 : nil }
    }

    func matches(color: String?, grade: String?, usesFont: Bool, tags: SectionTags? = nil) -> Bool {
        guard colors.isEmpty || color.map(colors.contains) == true, like.map({ tags?.has($0) == true }) ?? true else {
            return false
        }
        if from == nil, to == nil {
            return true
        }
        let scale = usesFont ? GradeScale.fontGrades : GradeScale.vGrades
        let low = from.flatMap(scale.firstIndex(of:)) ?? 0
        let high = to.flatMap(scale.firstIndex(of:)) ?? scale.count
        let places = grade.map { GradeScale.filedUnder($0, usesFont: usesFont) } ?? []
        return places.compactMap(scale.firstIndex(of:)).contains { $0 >= low && $0 <= high }
    }

    /// "Red, Blue · 6A and up · Dynamic".
    var words: String {
        let range: String? = switch (from, to) {
        case (nil, nil): nil
        case (nil, let to?): "up to \(to)"
        case (let from?, nil): "\(from) and up"
        case (let from?, let to?): from == to ? from : "\(from) to \(to)"
        }
        let parts = [colors.map(SectionColor.name).joined(separator: ", "), range ?? "", like?.name ?? ""]
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func isPast(in grades: [String]) -> Bool {
        guard let low = from.flatMap(grades.firstIndex(of:)), let high = to.flatMap(grades.firstIndex(of:)) else {
            return false
        }
        return low > high
    }
}
