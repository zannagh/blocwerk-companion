import Foundation

/// One hold, in its panel image's normalised space (0...1 on both axes).
struct HoldsDocumentHold: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    /// Its panel; nil for a legacy centre-photo or virtual hold.
    let panelId: UUID?
    let generation: Int
    let x: Double
    let y: Double
    let radius: Double
    /// Its paint colour key (`yellow`, `wood-light`...), if set.
    let color: String?
    /// `Hand`, `Foot`...
    let category: String
    /// `Crimp`, `Jug`..., if set.
    let handType: String?
    let onKickboard: Bool
    /// A virtual hold has no photo of its own; it is drawn dashed.
    let isVirtual: Bool
    /// Kept unconfirmed from an earlier generation: hidden on the wall view, faded on a boulder.
    let kept: Bool
    let stackedOn: UUID?
    /// The outer outline as offsets from the centre.
    let shape: [DocumentPoint]?
    let control: [DocumentPoint]?
    let holes: [[DocumentPoint]]?
    /// The direction a climber pulls on it: the arrow's tip as an offset from the centre (fractions of the photo's width
    /// and height); only its direction means something. Nil when none is set or the instance is older.
    var pull: DocumentPoint? = nil
    /// The shared hold product it is (see the document's `products`), or nil.
    var product: UUID? = nil
    /// A pinch's squeeze axis, stored like `pull` but without a direction (`a` and `-a` are the same line), or nil.
    var squeeze: DocumentPoint? = nil
    /// Which hold of the product's set it is, and how it is mounted; nil when unsaid or before 1.25.0.
    var setMember: UUID? = nil
    var mount: [String]? = nil

    enum CodingKeys: String, CodingKey {
        case id, panelId, generation, x, y, radius, color, category, handType, onKickboard
        case isVirtual = "virtual"
        case kept, stackedOn, shape, control, holes, pull, product, squeeze, setMember, mount
    }

    var isFoot: Bool {
        category == "Foot"
    }
}
