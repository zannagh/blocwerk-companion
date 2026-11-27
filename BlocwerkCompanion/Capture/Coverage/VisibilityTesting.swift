/// Decides whether a projected point is really seen, or hidden behind something.
protocol VisibilityTesting: Sendable {
    func isVisible(_ point: ProjectedPoint) -> Bool
}

/// Takes every point in the image as seen; for tests.
struct AlwaysVisible: VisibilityTesting {
    func isVisible(_ point: ProjectedPoint) -> Bool {
        true
    }
}
