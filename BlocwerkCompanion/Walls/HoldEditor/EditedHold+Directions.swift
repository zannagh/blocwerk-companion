/// A hold marked as changed is another one: the instance forgets the pull and squeeze it had, and keeps only those that are
/// sent with the mark.
extension EditedHold {
    /// Without what the instance forgets at the mark.
    var withoutDirections: EditedHold {
        var copy = self
        copy.pull = nil
        copy.squeeze = nil
        return copy
    }

    /// Marked here: what it still has as `read` was the old hold's. A direction the reader gave it stays.
    mutating func forgetDirections(of read: EditedHold) {
        for key in HoldDirection.allCases.map(\.key) where self[keyPath: key] == read[keyPath: key] {
            self[keyPath: key] = nil
        }
    }

    /// The mark is let go: it is the old hold again.
    mutating func recallDirections(of read: EditedHold) {
        for key in HoldDirection.allCases.map(\.key) where self[keyPath: key] == nil {
            self[keyPath: key] = read[keyPath: key]
        }
    }

    /// This hold as read, to compare a marked one in `now` with: the instance has its directions still, or forgot them at
    /// our mark.
    func forgotten(asIn now: EditedHold) -> EditedHold {
        var copy = withoutDirections
        for key in HoldDirection.allCases.map(\.key) where self[keyPath: key] == now[keyPath: key] {
            copy[keyPath: key] = now[keyPath: key]
        }
        return copy
    }
}
