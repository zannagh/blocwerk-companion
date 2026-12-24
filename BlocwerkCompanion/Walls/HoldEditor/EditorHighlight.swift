/// What a highlight shows on the open photo.
struct EditorHighlight: Equatable, Sendable {
    let key: HighlightKey
    let name: String
    let about: String
    /// Said instead of `about` while it has no hold.
    let nothing: String
    /// What its holds are, after their number.
    let word: String
    let chips: [HighlightChip]

    var count: Int {
        chips.reduce(0) { $0 + $1.count }
    }

    var isEmpty: Bool {
        count == 0
    }
}
