import Foundation

/// "Not checked", of a training photo's labels: the holds nobody vouched for yet.
extension EditorHighlight {
    static func unchecked(_ holds: [EditedHold], ids: [UUID]) -> EditorHighlight {
        let open = Set(ids)
        let lines = holds.filter { open.contains($0.id) }.map { ($0.id, "Not checked yet") }
        let chip = HighlightChip(
            key: "nk", name: "Not checked", word: "not checked",
            look: HighlightLook(color: rgb(0xFF, 0xC9, 0x4D), dash: [5, 3], sign: .question),
            lines: Dictionary(lines) { first, _ in first })
        return EditorHighlight(
            key: .unchecked, name: "Not checked",
            about: "Holds nobody has looked at yet. A hold you change or that lies in a checked area counts as checked.",
            nothing: "Every hold is checked", word: "not checked", chips: [chip], answered: "You said it is right")
    }
}
