import Foundation

extension String {
    /// Whether this is the wall's name as typed to confirm something. The keyboard sets curly apostrophes and quotes by
    /// itself, so those count as the straight ones.
    func names(_ wallName: String) -> Bool {
        plainQuotes(trimmingCharacters(in: .whitespacesAndNewlines))
            == plainQuotes(wallName.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func plainQuotes(_ text: String) -> String {
        String(text.map { character in
            switch character {
            case "\u{2018}", "\u{2019}", "\u{201A}": "'"
            case "\u{201C}", "\u{201D}", "\u{201E}": "\""
            default: character
            }
        })
    }
}
