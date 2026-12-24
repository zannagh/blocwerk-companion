import Foundation

extension EditedHold {
    /// The reader's changes (this hold against `base`, the state they were made on) put onto `now`, the instance's state
    /// as read again: a field the reader changed takes the reader's value, any other keeps the instance's, and a field
    /// both changed differently keeps the instance's (`clashed`), or the reader's without `keepsTheirs`. The result is
    /// edited on `now`'s revision.
    func replayed(from base: EditedHold, onto now: EditedHold, keepsTheirs: Bool = true) -> (hold: EditedHold, clashed: Bool) {
        var clash = Clash(keepsTheirs: keepsTheirs)
        var merged = now
        let geometry = Self.pick(
            HoldGeometry(x: x, y: y, radius: radius), HoldGeometry(x: base.x, y: base.y, radius: base.radius),
            HoldGeometry(x: now.x, y: now.y, radius: now.radius), &clash)
        merged.x = geometry.x
        merged.y = geometry.y
        merged.radius = geometry.radius
        merged.outline = Self.pick(outline, base.outline, now.outline, &clash)
        merged.name = Self.pick(name, base.name, now.name, &clash)
        merged.color = Self.pick(color, base.color, now.color, &clash)
        if merged.color == color, color != base.color {
            merged.colorStillProposed = colorStillProposed
        }
        merged.category = Self.pick(category, base.category, now.category, &clash)
        merged.isOnKickboard = Self.pick(isOnKickboard, base.isOnKickboard, now.isOnKickboard, &clash)
        merged.material = Self.pick(material, base.material, now.material, &clash)
        merged.handType = Self.pick(handType, base.handType, now.handType, &clash)
        return (merged, clash.isFound)
    }

    /// The reader's value where only the reader changed a field, the instance's otherwise; both changed it to different
    /// values: the instance's, and the clash is noted, or the reader's when theirs is not kept.
    private static func pick<T: Equatable>(_ mine: T, _ base: T, _ theirs: T, _ clash: inout Clash) -> T {
        guard mine != base else {
            return theirs
        }
        if clash.keepsTheirs, theirs != base, theirs != mine {
            clash.isFound = true
            return theirs
        }
        return mine
    }
}

/// What happens where both changed a field, and whether they did.
private struct Clash {
    let keepsTheirs: Bool
    var isFound = false
}
