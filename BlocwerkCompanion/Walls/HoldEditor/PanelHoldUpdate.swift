import Foundation

/// A changed hold. With `keepAbsent` only the fields set are written (a field set to nil clears it, one left out is
/// kept) and `expectedRevision` keeps a hold changed meanwhile from being overwritten; without it, the hold's whole state
/// (colour, category, kickboard, material and hand type as sent; outline and name kept).
struct PanelHoldUpdate: Encodable, Equatable, Sendable {
    let id: UUID
    var keepAbsent = false
    var expectedRevision: Int?
    /// x, y and radius, sent together or not at all.
    var geometry: HoldGeometry?
    var color: String??
    var colorStillProposed = false
    var category: String?
    var isOnKickboard: Bool?
    var material: String??
    var handType: String??
    /// The outline when it was changed; left out, the instance keeps its own.
    var outline: HoldShape?
    var name: String??
    /// What it sits on, when that was changed; left out, the instance keeps its own.
    var base: HoldBase?
    /// The pull direction and squeeze axis, when changed; nil inside clears.
    var pull: DocumentPoint??
    var squeeze: DocumentPoint??
    /// `pull` is the suggested one: written only while the hold still has a suggestion. The revision does not say whether it
    /// has, and where it has none the instance keeps what is there and says so in its answer's holds.
    var pullWasSuggested = false
    /// Ends the suggestion without a pull.
    var dropProposedPull = false
    /// The product, when changed; nil inside clears.
    var productId: UUID??
    /// Which hold of the set and how mounted, when changed; nil inside clears, left out the instance keeps its own.
    var setMemberId: UUID??
    var mount: [String]??

    private enum CodingKeys: String, CodingKey {
        case id, keepAbsent, expectedRevision, x, y, radius, color, colorStillProposed, category, isOnKickboard, material, handType, name
        case shapePoints, shapeControlPoints, resetToCircle, stackedOnHoldId, unstack, pull, squeeze, productId, pullWasSuggested, dropProposedPull
        case setMemberId, mount
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(WallPaths.id(id), forKey: .id)
        if keepAbsent {
            try c.encode(true, forKey: .keepAbsent)
        }
        try c.encodeIfPresent(expectedRevision, forKey: .expectedRevision)
        if let geometry {
            try c.encode(geometry.x, forKey: .x)
            try c.encode(geometry.y, forKey: .y)
            try c.encode(geometry.radius, forKey: .radius)
        }
        if let color {
            try c.encode(color, forKey: .color)
            try c.encode(colorStillProposed, forKey: .colorStillProposed)
        }
        try c.encodeIfPresent(category, forKey: .category)
        try c.encodeIfPresent(isOnKickboard, forKey: .isOnKickboard)
        if let material {
            try c.encode(material, forKey: .material)
        }
        if let handType {
            try c.encode(handType, forKey: .handType)
        }
        if let name {
            try c.encode(name, forKey: .name)
        }
        try c.encodeIfPresent(base?.holdId.map(WallPaths.id), forKey: .stackedOnHoldId)
        if base == .wall {
            try c.encode(true, forKey: .unstack)
        }
        if let points = outline?.points {
            try c.encode(points, forKey: .shapePoints)
            try c.encodeIfPresent(outline?.control, forKey: .shapeControlPoints)
        } else if outline != nil {
            try c.encode(true, forKey: .resetToCircle)
        }
        try encodeDirections(into: &c)
        if let productId {
            try c.encode(productId.map(WallPaths.id), forKey: .productId)
        }
        if let setMemberId {
            try c.encode(setMemberId.map(WallPaths.id), forKey: .setMemberId)
        }
        if let mount {
            try c.encode(mount, forKey: .mount)
        }
    }

    private func encodeDirections(into c: inout KeyedEncodingContainer<CodingKeys>) throws {
        if let pull {
            try c.encode(pull, forKey: .pull)
        }
        if pullWasSuggested {
            try c.encode(true, forKey: .pullWasSuggested)
        }
        if dropProposedPull {
            try c.encode(true, forKey: .dropProposedPull)
        }
        if let squeeze {
            try c.encode(squeeze, forKey: .squeeze)
        }
    }

    /// Whether it sends something a "Changed" mark would make the instance forget.
    var sendsForgettable: Bool {
        pull != nil || squeeze != nil || productId != nil || setMemberId != nil || mount != nil
    }

    /// Whether this update writes nothing but its id (with keepAbsent).
    var isEmpty: Bool {
        keepAbsent && geometry == nil && color == nil && category == nil && isOnKickboard == nil && material == nil && handType == nil
            && outline == nil && name == nil && base == nil && pull == nil && squeeze == nil && productId == nil
            && setMemberId == nil && mount == nil && !dropProposedPull
    }
}
