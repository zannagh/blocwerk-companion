/// What the Add tool gives a new hold, chosen before it is placed. It starts as the web's Add tool does.
struct NewHoldLook: Equatable, Sendable {
    var category = "Hand"
    var radius = 0.02
    private(set) var color: String?
    private(set) var material: String? = "PU"
    var isOnKickboard = false

    init(category: String = "Hand", radius: Double = 0.02) {
        (self.category, self.radius) = (category, radius)
    }

    /// Colour and material go by the rules of a hold.
    mutating func paint(_ color: String?) {
        choose { $0.paint(color) }
    }

    mutating func make(of material: String?) {
        choose { $0.make(of: material) }
    }

    func put(on hold: inout EditedHold) {
        (hold.category, hold.radius, hold.isOnKickboard) = (category, radius, isOnKickboard)
        (hold.color, hold.material) = (color, material)
    }

    private mutating func choose(_ edit: (inout EditedHold) -> Void) {
        var hold = EditedHold(x: 0, y: 0)
        put(on: &hold)
        edit(&hold)
        (color, material) = (hold.color, hold.material)
    }
}
