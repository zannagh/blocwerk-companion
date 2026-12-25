import Foundation

/// Colour and material stay in step: a wood tone is wood's colour, and wood has no other.
extension EditedHold {
    private static let wood = "Wood"

    /// A chosen colour; "No colour" leaves the material alone.
    mutating func paint(_ color: String?) {
        self.color = color
        colorStillProposed = false
        if HoldPalette.isWood(color) {
            material = Self.wood
        } else if color != nil, material == Self.wood {
            material = nil
        }
    }

    /// A chosen material, or none. A colour it cannot wear goes; a proposed colour that stays is still proposed.
    mutating func make(of material: String?) {
        guard material != self.material else {
            return
        }
        self.material = material
        let isWood = material == Self.wood
        if isWood != HoldPalette.isWood(color) {
            color = isWood ? "wood-medium" : nil
            colorStillProposed = false
        }
    }

    /// Takes another hold's colour, and with it that hold's material when its own cannot wear the colour.
    mutating func takeColour(of source: EditedHold) {
        if source.color != nil, HoldPalette.isWood(source.color) != (material == Self.wood) {
            material = source.material
        }
        paint(source.color)
    }
}
