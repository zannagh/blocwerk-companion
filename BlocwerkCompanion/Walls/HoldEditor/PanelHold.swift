import Foundation

/// One live hold of a panel photo as the hold editor loads it (`GET /api/v1/walls/{w}/panels/{p}/holds`).
struct PanelHold: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    /// Centre across and down the panel photo, 0..1.
    let x: Double
    let y: Double
    /// Radius in photo widths.
    let radius: Double
    /// The outline as offsets from the centre; nil for a circle.
    let shapePoints: [DocumentPoint]?
    let color: String?
    let hasProposedColor: Bool
    /// `Hand` or `Foot`.
    let category: String
    let material: String?
    let handType: String?
    let isOnKickboard: Bool
    let needsReview: Bool
    let isVirtual: Bool
    /// Somebody marked it as changed, which can be taken back; nil from an instance older than 1.18.0. `needsReview` does
    /// not say that: detection and a wall update set it too.
    var markedChanged: Bool? = nil
    /// The hold's revision, sent back as an update's `expectedRevision`; nil from an instance without revisions.
    var revision: Int? = nil
    /// The pull direction, product and squeeze axis.
    var pull: DocumentPoint? = nil
    var productId: UUID? = nil
    /// Which hold of the product's set it is, and how it is mounted; nil when unsaid or before 1.25.0.
    var setMemberId: UUID? = nil
    var mount: [String]? = nil
    var squeeze: DocumentPoint? = nil
    /// What the last wall update did to the hold; nil when it stayed as it was, and from an instance that does not say.
    var change: PanelHoldChange? = nil
    /// Of a smooth outline, the points it was drawn through; nil for one with corners.
    var shapeControlPoints: [DocumentPoint]? = nil
    var name: String? = nil
    /// The hold this one is screwed onto.
    var stackedOnHoldId: UUID? = nil
    /// The pocket holes of the outline, as offsets like it; nil from an instance that does not say.
    @SaidHoles var shapeHoles: [[DocumentPoint]]? = nil
    /// The pull direction a model suggests while there is no `pull`; nil without one and before 1.20.0.
    var proposedPull: ProposedPull? = nil
}
