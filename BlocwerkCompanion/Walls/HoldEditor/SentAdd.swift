/// What the instance may have of an added hold it has not answered for yet.
struct SentAdd: Equatable, Sendable {
    /// The hold as it was first sent.
    private(set) var first: EditedHold
    /// It was sent in another form after that.
    private(set) var hasChanged = false

    init(_ hold: EditedHold) {
        first = hold
    }

    /// Holds added here have their saved ids now.
    mutating func rename(_ progress: PanelHoldProgress) {
        first.base = first.base.renamed(progress)
    }

    mutating func send(_ hold: EditedHold) {
        hasChanged = hasChanged || hold != first
    }
}
