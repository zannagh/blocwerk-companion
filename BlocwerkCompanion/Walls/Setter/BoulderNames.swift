import Foundation

/// Name suggestions, as the server's `BoulderNameGenerator` and `BoulderVariantNames` make them.
enum BoulderNames {
    private static let maxLength = 256
    private static let maxVariantLength = 128

    /// A random "Adjective Noun" not taken on the wall (case-insensitive); after 24 collisions a number is added.
    static func generate<R: RandomNumberGenerator>(taken names: [String], using random: inout R) -> String {
        let taken = Set(names.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty })
        var candidate = compose(using: &random)
        for _ in 0..<24 where taken.contains(candidate.lowercased()) {
            candidate = compose(using: &random)
        }
        if !taken.contains(candidate.lowercased()) {
            return candidate
        }
        for suffix in 2... {
            let text = " \(suffix)"
            let numbered = String(candidate.prefix(maxLength - text.count)) + text
            if !taken.contains(numbered.lowercased()) {
                return numbered
            }
        }
        return candidate
    }

    static func generate(taken names: [String]) -> String {
        var random = SystemRandomNumberGenerator()
        return generate(taken: names, using: &random)
    }

    /// "Origin Variant", then "Origin Variant 2" and so on, the first one not taken; a trailing "Variant n" of the
    /// origin's own name is dropped first.
    static func variant(of origin: String, taken names: [String]) -> String {
        let taken = Set(names.map { $0.lowercased() })
        let base = origin.trimmingCharacters(in: .whitespaces)
            .replacing(/\s+[Vv][Aa][Rr][Ii][Aa][Nn][Tt](\s+\d+)?$/, with: "")
        for number in 1... {
            let suffix = number == 1 ? " Variant" : " Variant \(number)"
            let head = base.count + suffix.count > maxVariantLength
                ? String(base.prefix(maxVariantLength - suffix.count)).trimmingCharacters(in: .whitespaces) : base
            if !taken.contains((head + suffix).lowercased()) {
                return head + suffix
            }
        }
        return base + " Variant"
    }

    private static func compose<R: RandomNumberGenerator>(using random: inout R) -> String {
        let adjective = BoulderNameWords.adjectives.randomElement(using: &random) ?? "Steady"
        let noun = BoulderNameWords.nouns.randomElement(using: &random) ?? "Problem"
        return String("\(adjective) \(noun)".prefix(maxLength))
    }
}
