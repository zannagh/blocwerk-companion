import Foundation

/// A hold as the editor holds it while it is changed: a saved one (its id) or one added here (its id is the clientId
/// the save sends, so a resend adds it once).
struct EditedHold: Equatable, Identifiable, Sendable {
    /// The sizes the sliders offer, in photo widths. A hold read with another keeps it until a slider is moved.
    static let sizes = 0.003...0.08

    var id: UUID
    var isNew: Bool
    var x: Double
    var y: Double
    var radius: Double
    var outline: HoldShape
    var name: String?
    var color: String?
    /// The colour is still the detection's proposal (sent back unchanged it stays one).
    var colorStillProposed: Bool
    var category: String
    var material: String?
    var handType: String?
    var isOnKickboard: Bool
    var base: HoldBase
    var needsReview = false
    /// The mark as the instance has it; nil when it does not say.
    var isMarkedChanged: Bool?
    /// The revision the hold was read at; nil for an added hold or an instance without revisions.
    var revision: Int?
    /// The way it is pulled and a pinch's axis, sent when changed.
    var pull: DocumentPoint? {
        didSet {
            if pull != nil {
                proposedPull = nil
            }
        }
    }
    var squeeze: DocumentPoint?
    /// What a model suggests while there is no pull; a pull that is set ends it for good.
    var proposedPull: ProposedPull?
    /// The shared product it is, sent when changed.
    var productId: UUID? {
        didSet {
            // Which of the set and how mounted belong to the product they were said of.
            if productId != oldValue {
                (setMemberId, mount) = (nil, nil)
            }
        }
    }
    var setMemberId: UUID?
    var mount: [String]?
    /// Not to be seen in the photo (set on the web); never sent.
    private(set) var isVirtual = false
    /// What the last wall update did to it, as read.
    private(set) var change: PanelHoldChange?

    init(_ hold: PanelHold) {
        id = hold.id
        isNew = false
        x = hold.x
        y = hold.y
        radius = hold.radius
        outline = HoldShape(read: hold.shapePoints, control: hold.shapeControlPoints, holes: hold.shapeHoles)
        name = hold.name
        color = hold.color
        colorStillProposed = hold.hasProposedColor
        category = hold.category
        material = hold.material
        handType = hold.handType
        isOnKickboard = hold.isOnKickboard
        base = HoldBase(read: hold.stackedOnHoldId)
        needsReview = hold.needsReview
        isMarkedChanged = hold.markedChanged
        revision = hold.revision
        pull = hold.pull
        proposedPull = hold.pull == nil ? hold.proposedPull : nil
        productId = hold.productId
        setMemberId = hold.setMemberId
        mount = hold.mount
        squeeze = hold.squeeze
        isVirtual = hold.isVirtual
        change = hold.change
    }

    /// A new circle at a spot of the photo.
    init(clientId: UUID = UUID(), x: Double, y: Double, radius: Double = 0.02, category: String = "Hand", change: PanelHoldChange? = nil) {
        self.change = change
        id = clientId
        isNew = true
        self.x = x
        self.y = y
        self.radius = radius
        outline = .circle
        color = nil
        colorStillProposed = false
        self.category = category
        isOnKickboard = false
        base = .undecided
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

    /// What a typed name counts as: no blanks in front, not longer than the instance stores (64 units of UTF-16, as the web's
    /// field counts; no character is cut apart), and none when nothing is left.
    static func name(typed text: String) -> String? {
        var name = ""
        for character in text.drop(while: \.isWhitespace) {
            guard name.utf16.count + character.utf16.count <= 64 else {
                break
            }
            name.append(character)
        }
        return name.isEmpty ? nil : name
    }

    var shapePoints: [DocumentPoint]? {
        outline.points
    }

    var isFoot: Bool {
        category == "Foot"
    }

    var isUncoloured: Bool {
        color?.isEmpty ?? true
    }

    /// The update for this hold against its state as read: with a revision, only the changed fields (the rest is kept and
    /// a hold changed meanwhile is not overwritten); without one, its whole state, as the web editor sends it.
    func update(from read: EditedHold) -> PanelHoldUpdate {
        guard let revision = read.revision else {
            return PanelHoldUpdate(
                id: id, geometry: HoldGeometry(x: x, y: y, radius: radius), color: .some(color), colorStillProposed: colorStillProposed,
                category: category, isOnKickboard: isOnKickboard, material: .some(material), handType: .some(handType),
                outline: outline == read.outline ? nil : outline, name: name == read.name ? nil : .some(name),
                base: changedBase(from: read), pull: pull == read.pull ? nil : .some(pull),
                squeeze: squeeze == read.squeeze ? nil : .some(squeeze),
                productId: productId == read.productId ? nil : .some(productId),
                setMemberId: place(setMemberId, read.setMemberId, from: read),
                mount: place(mount, read.mount, from: read))
        }
        var update = PanelHoldUpdate(id: id, keepAbsent: true, expectedRevision: revision)
        if (x, y, radius) != (read.x, read.y, read.radius) {
            update.geometry = HoldGeometry(x: x, y: y, radius: radius)
        }
        if color != read.color || colorStillProposed != read.colorStillProposed {
            update.color = .some(color)
            update.colorStillProposed = colorStillProposed
        }
        update.outline = outline == read.outline ? nil : outline
        update.name = name == read.name ? nil : .some(name)
        update.base = changedBase(from: read)
        update.category = category == read.category ? nil : category
        update.isOnKickboard = isOnKickboard == read.isOnKickboard ? nil : isOnKickboard
        update.material = material == read.material ? nil : .some(material)
        update.handType = handType == read.handType ? nil : .some(handType)
        update.pull = pull == read.pull ? nil : .some(pull)
        update.pullWasSuggested = keepsSuggestion(of: read)
        update.dropProposedPull = pull == nil && read.proposedPull != nil && proposedPull == nil
        update.squeeze = squeeze == read.squeeze ? nil : .some(squeeze)
        update.productId = productId == read.productId ? nil : .some(productId)
        update.setMemberId = place(setMemberId, read.setMemberId, from: read)
        update.mount = place(mount, read.mount, from: read)
        return update
    }

    /// The set's hold or the mounting as an update says it. With another product the instance drops what was said
    /// before, so whatever is said now is sent, also where it reads the same.
    private func place<Value: Equatable>(_ value: Value?, _ was: Value?, from read: EditedHold) -> Value?? {
        value == was && (productId == read.productId || value == nil) ? nil : .some(value)
    }

    private func changedBase(from read: EditedHold) -> HoldBase? {
        base == read.base || base == .undecided ? nil : base
    }
}
