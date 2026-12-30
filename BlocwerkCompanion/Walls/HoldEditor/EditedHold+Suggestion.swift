import Foundation

extension DocumentPoint {
    /// Whether both point the same way, whatever their lengths.
    func pointsLike(_ other: DocumentPoint) -> Bool {
        let along = dx * other.dx + dy * other.dy
        return along > 0 && abs(dx * other.dy - dy * other.dx) < along * 1e-6
    }
}

/// The pull direction a model suggests: kept as it is, it becomes the hold's own.
extension EditedHold {
    mutating func keepSuggestion() {
        if let proposedPull, let way = Self.way(proposedPull, radius: radius) {
            pull = way
        }
    }

    /// Whether its pull is the one that was suggested for `read`, not one that was drawn.
    func keepsSuggestion(of read: EditedHold) -> Bool {
        guard read.pull == nil, let pull, let suggested = read.proposedPull else {
            return false
        }
        return pull.pointsLike(DocumentPoint(dx: suggested.dx, dy: suggested.dy))
    }

    private static func way(_ suggested: ProposedPull, radius: Double) -> DocumentPoint? {
        switch suggested.direction {
        case .sure?, .unsure?: HoldDirection.pull.stored(dx: suggested.dx, dy: suggested.dy, radius: radius)
        case .unknown?, nil: nil
        }
    }
}
