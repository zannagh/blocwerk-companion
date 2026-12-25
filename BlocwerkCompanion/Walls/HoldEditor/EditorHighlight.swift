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
    /// A line under the chips where their words need one.
    var legend: String?
    /// What the walk says while the holds of the chips are not known yet; nil once they are.
    var pending: String?
    /// What the walk says of a hold that was answered. With it, the walk goes on by itself once a hold is.
    var answered: String?

    /// The holds that are bright when it is chosen.
    var count: Int {
        chips.reduce(0) { $0 + ($1.startsOff ? 0 : $1.count) }
    }

    /// Whether it is known that there is nothing to choose.
    var isEmpty: Bool {
        pending == nil && chips.allSatisfy { $0.count == 0 }
    }
}
