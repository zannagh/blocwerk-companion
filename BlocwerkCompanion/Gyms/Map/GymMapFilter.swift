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

    /// `levels` says where each level stands (`LevelFilter.scale`) in a gym with its own grades; empty otherwise.
    func matches(
        color: String?, grade: String?, usesFont: Bool, tags: SectionTags? = nil, level: BoulderLevel? = nil,
        levels: @autoclosure () -> [String: Int] = [:]
    ) -> Bool {
        guard colors.isEmpty || color.map(colors.contains) == true, like.map({ tags?.has($0) == true }) ?? true else {
            return false
        }
        if from == nil, to == nil {
            return true
        }
        let byLevel = levels()
        let grades = usesFont ? GradeScale.fontGrades : GradeScale.vGrades
        let place = { (bound: String) in byLevel.isEmpty ? grades.firstIndex(of: bound) : byLevel[bound] }
        let (first, last) = (from.flatMap(place), to.flatMap(place))
        // A bound that is not in the scale keeps nothing: left out, it would show what was to be filtered away.
        guard from == nil || first != nil, to == nil || last != nil else {
            return false
        }
        let (low, high) = (first ?? 0, last ?? Int.max)
        let places = byLevel.isEmpty
            ? (grade.map { GradeScale.filedUnder($0, usesFont: usesFont) } ?? []).compactMap(grades.firstIndex(of:))
            : [level.flatMap { byLevel[LevelFilter.value($0)] }].compactMap(\.self)
        return places.contains { $0 >= low && $0 <= high }
    }

    /// "Red, Blue · 6A and up · Dynamic".
    var words: String {
        words(names: [:])
    }

    /// With a gym's own grades `names` says what each bound is called: "Level 3 and up".
    func words(names: [String: String]) -> String {
        let isLevel = [from, to].contains { $0?.hasPrefix(LevelFilter.mark) == true }
        let range = isLevel ? levelRange(names) : Self.range(from, to)
        let parts = [colors.map(SectionColor.name).joined(separator: ", "), range ?? "", like?.name ?? ""]
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private static func range(_ from: String?, _ to: String?) -> String? {
        switch (from, to) {
        case (nil, nil): nil
        case (nil, let to?): "up to \(to)"
        case (let from?, nil): "\(from) and up"
        case (let from?, let to?): from == to ? from : "\(from) to \(to)"
        }
    }

    /// A level nothing has any more has no name here, and its id says nothing to a reader.
    private func levelRange(_ names: [String: String]) -> String? {
        let called = { (bound: String) in names[bound].map { "level \($0)" } ?? "a level that is gone" }
        // "Level 3 to 5": the word once, where both ends are known.
        let end = to.map { bound in from.flatMap { names[$0] } != nil ? names[bound] ?? called(bound) : called(bound) }
        let words = Self.range(from.map(called), from == to ? from.map(called) : end)
        return words.map { $0.hasPrefix("level ") ? "L" + $0.dropFirst() : $0 }
    }

    private func isPast(in grades: [String]) -> Bool {
        guard let low = from.flatMap(grades.firstIndex(of:)), let high = to.flatMap(grades.firstIndex(of:)) else {
            return false
        }
        return low > high
    }
}
