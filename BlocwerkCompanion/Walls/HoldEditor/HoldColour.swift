/// A hold's colour and whether it is still the detection's proposal: one value, so that keeping a proposed colour is a change
/// like painting another one.
struct HoldColour: Equatable, Sendable {
    var name: String?
    var isStillProposed: Bool
}

extension EditedHold {
    var colour: HoldColour {
        get { HoldColour(name: color, isStillProposed: colorStillProposed) }
        set { (color, colorStillProposed) = (newValue.name, newValue.isStillProposed) }
    }
}
