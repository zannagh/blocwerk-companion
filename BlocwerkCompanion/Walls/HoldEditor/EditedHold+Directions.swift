/// A hold marked as changed is another one: the instance forgets the pull, squeeze and product it had, and keeps only those
/// that are sent with the mark.
extension EditedHold {
    /// Without what the instance forgets at the mark.
    var withoutForgotten: EditedHold {
        var copy = self
        copy.pull = nil
        copy.proposedPull = nil
        copy.squeeze = nil
        copy.productId = nil
        return copy
    }

    /// Marked here: what it still has as `read` was the old hold's. What the reader gave it stays.
    mutating func forgetOldHold(_ read: EditedHold) {
        for key in HoldDirection.allCases.map(\.key) where self[keyPath: key] == read[keyPath: key] {
            self[keyPath: key] = nil
        }
        proposedPull = nil
        if productId == read.productId {
            productId = nil
        }
    }

    /// The mark is let go: it is the old hold again.
    mutating func recallOldHold(_ read: EditedHold) {
        for key in HoldDirection.allCases.map(\.key) where self[keyPath: key] == nil {
            self[keyPath: key] = read[keyPath: key]
        }
        proposedPull = pull == nil ? read.proposedPull : nil
        productId = productId ?? read.productId
        if productId == read.productId {
            (setMemberId, mount) = (setMemberId ?? read.setMemberId, mount ?? read.mount)
        }
    }

    /// This hold as read, to compare a marked one in `now` with: the instance has these still, or forgot them at our mark.
    func forgotten(asIn now: EditedHold) -> EditedHold {
        var copy = withoutForgotten
        for key in HoldDirection.allCases.map(\.key) where self[keyPath: key] == now[keyPath: key] {
            copy[keyPath: key] = now[keyPath: key]
        }
        if productId == now.productId {
            copy.productId = now.productId
            (copy.setMemberId, copy.mount) = (now.setMemberId, now.mount)
        }
        return copy
    }
}
