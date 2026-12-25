/// "Missing details": the holds without a colour, and the hand holds with one but without a grip type.
extension EditorHighlight {
    /// "No grip type" starts off: on many walls nobody records it.
    static func missing(_ holds: [EditedHold]) -> EditorHighlight {
        let uncoloured = holds.filter { $0.color?.isEmpty ?? true }
        let ungripped = holds.filter { !($0.color?.isEmpty ?? true) && $0.category == "Hand" && $0.handType == nil }
        return EditorHighlight(
            key: .missing, name: "Missing details", about: "Holds without a colour or a grip type",
            nothing: "Every hold has its colour and its grip type", word: "without a colour",
            chips: [
                chip(
                    "nc", "No colour", "without a colour", "It has no colour yet",
                    HighlightLook(color: rgb(0xFF, 0xC9, 0x4D), dash: [], sign: .drop), uncoloured),
                chip(
                    "nt", "No grip type", "without a grip type", "It has no grip type yet",
                    HighlightLook(color: rgb(0x7C, 0xBC, 0xFF), dash: [7, 3], sign: .fingers), ungripped, startsOff: true),
            ])
    }

    private static func chip(
        _ key: String, _ name: String, _ word: String, _ line: String, _ look: HighlightLook, _ holds: [EditedHold],
        startsOff: Bool = false
    ) -> HighlightChip {
        let lines = holds.map { ($0.id, line) }
        return HighlightChip(
            key: key, name: name, word: word, look: look, lines: Dictionary(lines) { first, _ in first }, startsOff: startsOff)
    }
}
