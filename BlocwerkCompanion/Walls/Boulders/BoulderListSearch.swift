import Foundation

/// The wall view's search, as the web's `BoulderListSearch`: the query is folded (lower case, no accents) and split
/// into words; a boulder matches when every word is somewhere in its name, grade, setter byline, variant names or any
/// grade of its row (the variants' and a circuit's for more laps), in any order.
enum BoulderListSearch {
    static func terms(_ query: String) -> [String] {
        fold(query).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static func matches(
        _ boulder: BouldersDocumentBoulder, terms: [String], variantNames: [String], grades: [String?] = []
    ) -> Bool {
        guard !terms.isEmpty else {
            return true
        }
        let shown = [boulder.name, boulder.grade ?? "", boulder.setBy] + variantNames + grades.compactMap { $0 }
        let haystack = fold(shown.joined(separator: "\n"))
        return terms.allSatisfy { haystack.contains($0) }
    }

    /// Lower case without accents; the letters that do not decompose are spelled out as the web does.
    static func fold(_ text: String) -> String {
        var folded = text.lowercased().folding(options: .diacriticInsensitive, locale: nil)
        for (letter, plain) in [("ß", "ss"), ("ł", "l"), ("ø", "o"), ("æ", "ae"), ("đ", "d"), ("œ", "oe")] {
            folded = folded.replacingOccurrences(of: letter, with: plain)
        }
        return folded
    }
}
