import Foundation

extension EditedHold {
    /// The reader's changes (this hold against `base`, the state they were made on) put onto `now`, the instance's state
    /// as read again: a field the reader changed takes the reader's value, any other keeps the instance's, and a field
    /// both changed differently keeps the instance's (`clashed`). The result is edited on `now`'s revision.
    func replayed(from base: EditedHold, onto now: EditedHold) -> (hold: EditedHold, clashed: Bool) {
        var clashed = false
        var merged = now
        let geometry = Self.pick(
            HoldGeometry(x: x, y: y, radius: radius), HoldGeometry(x: base.x, y: base.y, radius: base.radius),
            HoldGeometry(x: now.x, y: now.y, radius: now.radius), &clashed)
        merged.x = geometry.x
        merged.y = geometry.y
        merged.radius = geometry.radius
        merged.outline = Self.pick(outline, base.outline, now.outline, &clashed)
        merged.name = Self.pick(name, base.name, now.name, &clashed)
        merged.colour = Self.pick(colour, base.colour, now.colour, &clashed)
        merged.category = Self.pick(category, base.category, now.category, &clashed)
        merged.isOnKickboard = Self.pick(isOnKickboard, base.isOnKickboard, now.isOnKickboard, &clashed)
        merged.material = Self.pick(material, base.material, now.material, &clashed)
        merged.handType = Self.pick(handType, base.handType, now.handType, &clashed)
        merged.proposedPull = Self.pick(proposedPull, base.proposedPull, now.proposedPull, &clashed)
        if keepsSuggestion(of: base), now.pull == nil, now.proposedPull == nil {
            // Somebody set a direction and cleared it, or removed the suggestion: a guess does not overrule that.
            clashed = true
        } else {
            merged.pull = Self.pick(pull, base.pull, now.pull, &clashed)
        }
        merged.squeeze = Self.pick(squeeze, base.squeeze, now.squeeze, &clashed)
        merged.productId = Self.pick(productId, base.productId, now.productId, &clashed)
        // Undecided is no wish of the reader's.
        merged.base = self.base == .undecided ? now.base : Self.pick(self.base, base.base, now.base, &clashed)
        return (merged, clashed)
    }

    /// The reader's value where only the reader changed a field, the instance's otherwise; both changed it to different
    /// values: the instance's, and `clashed` is set.
    private static func pick<T: Equatable>(_ mine: T, _ base: T, _ theirs: T, _ clashed: inout Bool) -> T {
        guard mine != base else {
            return theirs
        }
        if theirs != base, theirs != mine {
            clashed = true
            return theirs
        }
        return mine
    }
}
