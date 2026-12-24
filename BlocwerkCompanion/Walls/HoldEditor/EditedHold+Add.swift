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
    func completing(_ stored: EditedHold) -> EditedHold {
        var whole = stored
        whole.name = stored.name ?? name
        whole.isOnKickboard = stored.isOnKickboard || isOnKickboard
        if outline.isSmooth, !stored.outline.isSmooth {
            whole.outline = outline
        }
        return whole
    }
}
