import simd

/// Lets a frame count as a new view only after the camera moved or turned enough since the
/// last counted one, so standing still does not pile up views.
struct ViewGate: Equatable, Sendable {
    private var last: CoverageCamera?

    mutating func admits(_ camera: CoverageCamera) -> Bool {
        guard let last else {
            self.last = camera
            return true
        }
        let moved = simd_distance(last.position, camera.position)
        let cosine = simd_dot(last.forward, camera.forward).clampedToUnit
        let turned = acos(cosine) * 180 / .pi
        guard moved >= CoverageRules.newViewMetres || turned >= CoverageRules.newViewDegrees else {
            return false
        }
        self.last = camera
        return true
    }
}

extension Float {
    var clampedToUnit: Float {
        Swift.min(Swift.max(self, -1), 1)
    }
}
