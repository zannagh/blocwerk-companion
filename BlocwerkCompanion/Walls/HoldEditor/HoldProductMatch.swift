/// Product names compare by their letters and digits, without case or accents.
enum HoldProductMatch {
    static func key(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber }
    }

    static func isSame(_ a: String, _ b: String) -> Bool {
        key(a) == key(b)
    }

    static func matches(_ name: String, typed: String) -> Bool {
        let wanted = key(typed)
        return wanted.isEmpty || key(name).contains(wanted)
    }

    /// What is typed as the name of something new: nil when it has no letter or digit, or `names` has it already.
    static func newName(typed: String, among names: [String]) -> String? {
        let name = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return key(name).isEmpty || names.contains { isSame($0, name) } ? nil : name
    }

    /// Not longer than the instance stores, counted in units of UTF-16; no character is cut apart.
    static func limited(_ text: String, to limit: Int) -> String {
        var cut = ""
        for character in text {
            guard cut.utf16.count + character.utf16.count <= limit else {
                break
            }
            cut.append(character)
        }
        return cut
    }
}
