import Foundation

/// Sending a hold that was added here.
extension EditedHold {
    var asAdd: PanelHoldAdd {
        PanelHoldAdd(
            clientId: id, x: x, y: y, radius: radius, color: color, category: category, shapePoints: shapePoints,
            material: material, handType: handType, name: name, isOnKickboard: isOnKickboard, shapeControlPoints: outline.control)
    }

    /// What an older instance keeps of this hold when it is added.
    var bare: EditedHold {
        var bare = self
        bare.name = nil
        bare.isOnKickboard = false
        bare.outline = shapePoints.map(HoldShape.init(corners:)) ?? .circle
        return bare
    }

    /// The added hold as the instance stored it, with what it left out put on again: the name, the kickboard and the points
    /// of a smooth outline, which an older instance does not take with an added hold. Equal to `stored` when nothing is
    /// missing, else the difference is an unsaved edit.
    ///
    /// An instance adds a hold once and answers a resend with what it has. When the answer to an earlier send was lost,
    /// `stored` can therefore be the hold as it was `first` sent: what was changed here since then is put on again too.
    /// Where someone else changed the same thing meanwhile, their value is kept (`clashed`).
    func completing(_ stored: EditedHold, first: EditedHold) -> (hold: EditedHold, clashed: Bool) {
        // At revision 0 nobody has touched it: it differs from the first send only by what the instance left out.
        var (whole, clashed) = replayed(from: first, onto: stored, keepsTheirs: (stored.revision ?? 0) > 0)
        whole.name = whole.name ?? name
        whole.isOnKickboard = whole.isOnKickboard || isOnKickboard
        if outline.isSmooth, !whole.outline.isSmooth {
            whole.outline = outline
        }
        return (whole, clashed)
    }
}
