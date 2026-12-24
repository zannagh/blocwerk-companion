/// What the instance may have of an added hold it has not answered for yet.
struct SentAdd: Equatable, Sendable {
    /// The hold as it was first sent.
    let first: EditedHold
    /// It was sent in another form after that.
    private(set) var hasChanged = false

    init(_ hold: EditedHold) {
        first = hold
    }

    mutating func send(_ hold: EditedHold) {
        hasChanged = hasChanged || hold != first
    }
}
