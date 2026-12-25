import Foundation

/// Sending a hold that was added here.
extension EditedHold {
    var asAdd: PanelHoldAdd {
        PanelHoldAdd(
            clientId: id, x: x, y: y, radius: radius, color: color, category: category, shapePoints: shapePoints,
            material: material, handType: handType, name: name, isOnKickboard: isOnKickboard, shapeControlPoints: outline.control,
            base: base)
    }

    /// What an older instance keeps of this hold when it is added.
    var bare: EditedHold {
        var bare = self
        bare.name = nil
        bare.isOnKickboard = false
        bare.base = .undecided
        bare.outline = shapePoints.map(HoldShape.init(corners:)) ?? .circle
        return bare
    }

    /// The added hold as the instance stored it, with what it left out put on again: the name, the kickboard, the base and the
    /// points of a smooth outline, which an older instance does not take with an added hold. Equal to `stored` when nothing is
    /// missing, else the difference is an unsaved edit.
    ///
    /// An instance adds a hold once and answers a resend with what it has. When the answer to an earlier send was lost,
    /// `stored` can therefore be the hold as it was sent before: what was changed here since then is put on again too.
    /// Where someone else changed the same thing meanwhile, their value is kept (`clashed`).
    func completing(_ stored: EditedHold, sent: SentAdd) -> (hold: EditedHold, clashed: Bool) {
        // At revision 0 nobody else has touched it. Which of the sent forms it is cannot be told: this one is meant.
        if sent.hasChanged, (stored.revision ?? 0) == 0 {
            return (written(onto: stored), false)
        }
        // What the instance left out is no change of someone else's.
        var base = sent.first
        base.name = stored.name == nil ? nil : base.name
        base.isOnKickboard = base.isOnKickboard && stored.isOnKickboard
        base.base = stored.base
        if base.outline.isSmooth, !stored.outline.isSmooth {
            base.outline = stored.outline
        }
        return replayed(from: base, onto: stored)
    }

    /// Every field that can be edited here, on the instance's hold.
    private func written(onto stored: EditedHold) -> EditedHold {
        var hold = stored
        (hold.x, hold.y, hold.radius, hold.outline) = (x, y, radius, outline)
        (hold.name, hold.color, hold.colorStillProposed) = (name, color, colorStillProposed)
        (hold.category, hold.material, hold.handType, hold.isOnKickboard) = (category, material, handType, isOnKickboard)
        hold.base = base == .undecided ? stored.base : base
        return hold
    }
}
