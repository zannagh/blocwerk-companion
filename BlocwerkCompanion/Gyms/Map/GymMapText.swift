import CoreGraphics

/// One line of a word on the map. Its size does not follow Dynamic Type: the shapes do not grow with it.
struct GymMapText: Equatable, Sendable {
    let text: String
    let size: CGFloat
    let weight: CGFloat
    var tone = GymMapTone.heading
    /// Neighbouring lines of one group stand in one pill; a line without a group stands bare.
    var group: String?

    var height: CGFloat { size * 1.28 }
}
