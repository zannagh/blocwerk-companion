/// The wall box as stored in the manifest: three points in ARKit world (the floor ends and the
/// top above the first one) and how far the box reaches out from and behind the base line.
struct WallBoxRecord: Codable, Equatable, Sendable {
    var floorStart: [Float]
    var floorEnd: [Float]
    var top: [Float]
    var height: Float
    var width: Float
    /// Metres out from the base line, towards the climber.
    var front: Float
    /// Metres behind the base line.
    var back: Float
    /// Unit vector out of the wall.
    var normal: [Float]
    /// The world origin the points refer to (see `CaptureSegment.worldFrame`).
    var worldFrame: Int

    init(_ box: WallBox, worldFrame: Int) {
        floorStart = box.floorStart.elements
        floorEnd = box.floorEnd.elements
        top = box.top.elements
        height = box.height
        width = box.width
        front = box.front
        back = box.back
        normal = box.normal.elements
        self.worldFrame = worldFrame
    }

    var box: WallBox? {
        guard floorStart.count == 3, floorEnd.count == 3 else {
            return nil
        }
        return WallBox(
            floorStart: SIMD3(floorStart[0], floorStart[1], floorStart[2]),
            floorEnd: SIMD3(floorEnd[0], floorEnd[1], floorEnd[2]),
            height: height, front: front, back: back)
    }
}

extension SIMD3<Float> {
    var elements: [Float] {
        [x, y, z]
    }
}
