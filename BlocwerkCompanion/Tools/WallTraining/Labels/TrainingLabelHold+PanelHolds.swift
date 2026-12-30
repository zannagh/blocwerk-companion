import Foundation

/// Between a label and what the hold editor reads and sends.
extension TrainingLabelHold {
    init(added add: PanelHoldAdd) {
        self.init(
            id: add.clientId, x: add.x, y: add.y, radius: add.radius, shape: add.shapePoints, color: add.color,
            category: add.category, material: add.material, handType: add.handType, onKickboard: add.isOnKickboard,
            name: add.name)
    }

    /// This label with the update's fields laid over it; a field the update leaves out keeps its value.
    func updated(by update: PanelHoldUpdate) -> TrainingLabelHold {
        var hold = self
        if let geometry = update.geometry {
            (hold.x, hold.y, hold.radius) = (geometry.x, geometry.y, geometry.radius)
        }
        if let color = update.color {
            hold.color = color
        }
        hold.category = update.category ?? hold.category
        hold.onKickboard = update.isOnKickboard ?? hold.onKickboard
        if let material = update.material {
            hold.material = material
        }
        if let handType = update.handType {
            hold.handType = handType
        }
        if let name = update.name {
            hold.name = name
        }
        // Nil inside clears.
        if let pull = update.pull {
            hold.pull = pull
        }
        if let squeeze = update.squeeze {
            hold.squeeze = squeeze
        }
        // A circle has no points.
        if let outline = update.outline {
            hold.shape = outline.points
        }
        return hold
    }

    func panelHold(control: [DocumentPoint]?) -> PanelHold {
        PanelHold(
            id: id, x: x, y: y, radius: radius, shapePoints: shape, color: color, hasProposedColor: false, category: category,
            material: material, handType: handType, isOnKickboard: onKickboard, needsReview: false, isVirtual: false,
            pull: pull, squeeze: squeeze, shapeControlPoints: control, name: name)
    }
}
