import Foundation

extension GymMapWords {
    /// What stands on each floor's button over the map, as on the web: a short name ("Ground floor" is G, "Level 2" is L2),
    /// or the floors' numbers where the short names would clash or a name gives nothing to shorten.
    static func floorLabels(_ names: [String]) -> [String] {
        let short = names.map(abbreviated)
        let isClear = !short.contains("") && Set(short.map { $0.lowercased() }).count == short.count
        return isClear ? short : names.indices.map { "\($0 + 1)" }
    }

    private static func abbreviated(_ name: String) -> String {
        var words = name.split(whereSeparator: \.isWhitespace)
        if words.count > 1, words.last?.lowercased() == "floor" {
            words.removeLast()
        }
        return words.map { $0.first?.isNumber == true ? String($0) : $0.prefix(1).uppercased() }.joined()
    }
}
