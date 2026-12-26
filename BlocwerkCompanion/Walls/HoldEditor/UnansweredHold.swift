/// A saved hold as it was sent in saves whose answer never came: the instance may have any of these forms, or none.
struct UnansweredHold: Equatable, Sendable {
    private var forms: [EditedHold] = []
    private var isMarked = false
    private var isUnmarked = false
    /// Directions or a product were sent with the mark: the instance writes them once more after it.
    private var isDirected = false
    private var isDiscarded = false

    mutating func add(_ hold: EditedHold, isMarked: Bool, isUnmarked: Bool = false, isDirected: Bool = false) {
        if !forms.contains(hold) {
            forms.append(hold)
        }
        self.isMarked = self.isMarked || isMarked
        self.isUnmarked = self.isUnmarked || isUnmarked
        self.isDirected = self.isDirected || (isMarked && isDirected)
        isDiscarded = false
    }

    /// Holds added here have their saved ids now.
    mutating func rename(_ progress: PanelHoldProgress) {
        for index in forms.indices {
            forms[index].base = forms[index].base.renamed(progress)
        }
    }

    /// The reader has let the changes go: what is back as it was read is no edit any more.
    mutating func discard() {
        isDiscarded = true
    }

    /// `read` with what our saves explain in `now`: what differs from it after that is somebody else's.
    func accounted(_ read: EditedHold, for now: EditedHold) -> EditedHold {
        let othersWereThere = othersWereThere(read, now)
        var base = read
        for form in forms {
            for part in HoldPart.all where part.isSame(form, now) || (othersWereThere && part.isSame(read, now) && !part.isSame(form, read)) {
                part.copy(form, &base)
            }
        }
        // Our mark made the instance forget them.
        for key in HoldDirection.allCases.map(\.key) where isMarked && now[keyPath: key] == nil {
            base[keyPath: key] = nil
        }
        if isMarked && now.productId == nil {
            base.productId = nil
        }
        return base
    }

    /// Whether `hold` still has a value that we sent and that, as far as can be told, somebody else put back: theirs is kept,
    /// and the reader has to be told so.
    func isPutBack(_ hold: EditedHold, read: EditedHold, now: EditedHold) -> Bool {
        guard !isDiscarded, othersWereThere(read, now) else {
            return false
        }
        return forms.contains { form in
            HoldPart.all.contains { $0.isSame(read, now) && !$0.isSame(form, read) && $0.isSame(form, hold) }
        }
    }

    /// What `hold` was edited from, given what is `accounted` for.
    func base(_ accounted: EditedHold, read: EditedHold, for hold: EditedHold) -> EditedHold {
        var base = accounted
        for part in HoldPart.all where isDiscarded && part.isSame(hold, read) {
            part.copy(read, &base)
        }
        return base
    }

    /// `read` without the parts that `hold` has back as they were read but that were sent otherwise in between: the instance
    /// may have the other value, so they have to be sent as well.
    func unsettled(_ read: EditedHold, for hold: EditedHold) -> EditedHold {
        var base = read
        for form in forms where !isDiscarded {
            for part in HoldPart.all where part.isSame(hold, read) && !part.isSame(form, read) {
                part.copy(form, &base)
            }
        }
        return base
    }

    /// The instance counts a revision for every save that changes what the editor shows. All our saves were made on the
    /// revision read, so at most one update of them was stored, a mark for review counts once, and so do the directions written
    /// again after it. With more than that a value that is as it was read may have been put back by somebody else.
    private func othersWereThere(_ read: EditedHold, _ now: EditedHold) -> Bool {
        guard let known = read.revision, let after = now.revision else {
            return false
        }
        let before = known + (isDirected ? 1 : 0)
        return after > before + (countsMark(on: read) ? 2 : 1)
    }

    /// A mark set or taken back changes the hold once; one it has already, or before 1.18.0 one on a hold to be reviewed, does not.
    private func countsMark(on read: EditedHold) -> Bool {
        isUnmarked || (isMarked && !(read.isMarkedChanged ?? read.needsReview))
    }
}
