/// "Suggested colours": the holds whose colour was read from the photo and is not confirmed yet.
extension EditorHighlight {
    static func suggested(_ holds: [EditedHold]) -> EditorHighlight {
        let lines = holds.filter(\.colorStillProposed).map { ($0.id, "Suggested: \(HoldPalette.displayName($0.color))") }
        let chip = HighlightChip(
            key: "sc", name: "Suggested", word: "with a suggested colour",
            look: HighlightLook(color: rgb(0x5B, 0xE0, 0xD8), dash: [6, 3], sign: .question),
            lines: Dictionary(lines) { first, _ in first })
        return EditorHighlight(
            key: .suggested, name: "Suggested colours", about: "Read from the photo, not confirmed yet",
            nothing: "None is waiting on this photo", word: "with a suggested colour", chips: [chip],
            answered: "You can still change its colour")
    }
}
