import Foundation

/// A hold as the editor holds it while it is changed: a saved one (its id) or one added here (its id is the clientId
/// the save sends, so a resend adds it once).
struct EditedHold: Equatable, Identifiable, Sendable {
    var id: UUID
    var isNew: Bool
    var x: Double
    var y: Double
    var radius: Double
    var shapePoints: [DocumentPoint]?
    var color: String?
    /// The colour is still the detection's proposal (sent back unchanged it stays one).
    var colorStillProposed: Bool
    var category: String
    var material: String?
    var handType: String?
    var isOnKickboard: Bool
    var needsReview = false

    init(_ hold: PanelHold) {
        id = hold.id
        isNew = false
        x = hold.x
        y = hold.y
        radius = hold.radius
        shapePoints = hold.shapePoints
        color = hold.color
        colorStillProposed = hold.hasProposedColor
        category = hold.category
        material = hold.material
        handType = hold.handType
        isOnKickboard = hold.isOnKickboard
        needsReview = hold.needsReview
    }

    /// A new circle at a spot of the photo.
    init(clientId: UUID = UUID(), x: Double, y: Double, radius: Double = 0.02, category: String = "Hand") {
        id = clientId
        isNew = true
        self.x = x
        self.y = y
        self.radius = radius
        color = nil
        colorStillProposed = false
        self.category = category
        isOnKickboard = false
    }

    /// The same hold once the instance saved it under `id`.
    func saved(as id: UUID) -> EditedHold {
        var copy = self
        copy.id = id
        copy.isNew = false
        return copy
    }

    /// Whether a spot (0..1 of the photo) lies on the hold: within its radius on each axis, as it is drawn.
    func contains(x px: Double, y py: Double, slack: Double = 1.2) -> Bool {
        let r = max(radius, 0.004) * slack
        let dx = (px - x) / r
        let dy = (py - y) / r
        return dx * dx + dy * dy <= 1
    }

    var isFoot: Bool {
        category == "Foot"
    }

    /// An added hold as the instance takes it. The add has no kickboard: that is set on a saved hold.
    var asAdd: PanelHoldAdd {
        PanelHoldAdd(clientId: id, x: x, y: y, radius: radius, color: color, category: category, shapePoints: shapePoints,
                     material: material, handType: handType)
    }

    /// Its whole state, as the web editor sends a changed hold.
    var asUpdate: PanelHoldUpdate {
        PanelHoldUpdate(id: id, x: x, y: y, radius: radius, color: color, colorStillProposed: colorStillProposed,
                        category: category, isOnKickboard: isOnKickboard, material: material, handType: handType)
    }
}
