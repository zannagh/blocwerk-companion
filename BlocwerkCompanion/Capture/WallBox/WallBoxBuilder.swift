import simd

/// Builds the wall box from three taps: the two floor ends, then the top edge.
struct WallBoxBuilder: Equatable, Sendable {
    static let minimumWidth: Float = 0.5
    static let heightRange: ClosedRange<Float> = 0.5...8
    static let frontRange: ClosedRange<Float> = 0.3...4

    private(set) var floorStart: SIMD3<Float>?
    private(set) var floorEnd: SIMD3<Float>?
    private(set) var box: WallBox?
    /// Why the last tap was not taken.
    private(set) var problem: String?

    var step: WallBoxStep {
        if box != nil {
            return .done
        }
        if floorStart == nil {
            return .floorStart
        }
        return floorEnd == nil ? .floorEnd : .top
    }

    /// - Parameters:
    ///   - hit: the surface point under the tap, if the phone found one.
    ///   - ray: the ray from the camera through the tap.
    ///   - camera: the camera position, to tell which side of the wall the climber is on.
    /// - Returns: whether the tap was used.
    @discardableResult
    mutating func tap(hit: SIMD3<Float>?, ray: Ray, camera: SIMD3<Float>) -> Bool {
        problem = nil
        switch step {
        case .floorStart:
            guard let hit else {
                return refuse("No surface found there. Aim at the bottom of the wall.")
            }
            floorStart = hit
        case .floorEnd:
            return placeFloorEnd(hit, camera: camera)
        case .top:
            return placeTop(ray)
        case .done:
            return false
        }
        return true
    }

    mutating func setHeight(_ height: Float) {
        box?.height = height.clamped(to: Self.heightRange)
    }

    mutating func setFront(_ front: Float) {
        box?.front = front.clamped(to: Self.frontRange)
    }

    mutating func reset() {
        self = WallBoxBuilder()
    }

    /// Starts from a known box, for example one placed by the mock scan.
    mutating func use(_ box: WallBox) {
        floorStart = box.floorStart
        floorEnd = box.floorEnd
        self.box = box
        problem = nil
    }

    private mutating func placeFloorEnd(_ hit: SIMD3<Float>?, camera: SIMD3<Float>) -> Bool {
        guard let hit, let floorStart else {
            return refuse("No surface found there. Aim at the bottom of the wall.")
        }
        var candidate = WallBox(floorStart: floorStart, floorEnd: hit, height: 0)
        guard candidate.width >= Self.minimumWidth else {
            return refuse("The two ends are too close together.")
        }
        // The climber stands in front of the wall: the box faces the camera.
        if candidate.local(camera).z < 0 {
            candidate = candidate.flipped()
        }
        self.floorStart = candidate.floorStart
        floorEnd = candidate.floorEnd
        return true
    }

    private mutating func placeTop(_ ray: Ray) -> Bool {
        guard let floorStart, let floorEnd else {
            return false
        }
        let base = WallBox(floorStart: floorStart, floorEnd: floorEnd, height: 0)
        guard let point = ray.intersect(planePoint: base.origin, normal: base.normal) else {
            return refuse("Aim at the wall's top edge.")
        }
        let height = point.y - base.origin.y
        guard Self.heightRange.contains(height) else {
            return refuse("That is not a plausible wall height. Tap the top edge.")
        }
        var box = base
        box.height = height
        self.box = box
        return true
    }

    private mutating func refuse(_ message: String) -> Bool {
        problem = message
        return false
    }
}
