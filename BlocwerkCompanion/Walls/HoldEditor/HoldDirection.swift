import Foundation

/// One of a hold's two directions, and how long its stored vector is.
enum HoldDirection: Equatable, Sendable {
    /// The way a climber pulls on it.
    case pull
    /// A pinch's axis, thumb towards fingers.
    case squeeze

    var title: String {
        switch self {
        case .pull: "Pull direction"
        case .squeeze: "Squeeze"
        }
    }

    var key: WritableKeyPath<EditedHold, DocumentPoint?> {
        switch self {
        case .pull: \.pull
        case .squeeze: \.squeeze
        }
    }

    /// The web's lengths, in the photo's fractions like the vector: a pull keeps its own between 1.2 and 3.5 radii, a squeeze
    /// is always 2. `dx` and `dy` must not both be zero.
    func stored(dx: Double, dy: Double, radius: Double) -> DocumentPoint {
        let radius = max(radius, 0.005)
        let length = (dx * dx + dy * dy).squareRoot()
        let wanted = self == .pull ? min(max(length, radius * 1.2), radius * 3.5) : radius * 2
        return DocumentPoint(dx: dx * wanted / length, dy: dy * wanted / length)
    }
}
