import Foundation

/// One of a hold's two directions, and how long its stored vector is.
enum HoldDirection: CaseIterable, Equatable, Sendable {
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
    /// is always 2 and points right, or straight down, as the instance turns it. `dx` and `dy` must not both be zero.
    func stored(dx: Double, dy: Double, radius: Double) -> DocumentPoint {
        let radius = max(radius, 0.005)
        let length = (dx * dx + dy * dy).squareRoot()
        let wanted = self == .pull ? min(max(length, radius * 1.2), radius * 3.5) : radius * 2
        let isTurned = self == .squeeze && (dx < 0 || (dx == 0 && dy < 0))
        let scale = (isTurned ? -wanted : wanted) / length
        // Never a minus zero: it would not be told as the same.
        return DocumentPoint(dx: dx == 0 ? 0 : dx * scale, dy: dy == 0 ? 0 : dy * scale)
    }
}
