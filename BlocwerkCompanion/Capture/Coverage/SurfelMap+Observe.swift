import simd

extension SurfelMap {
    /// Looks at the surface through one frame and keeps what is new: a direction not seen
    /// before or a sharper view.
    @discardableResult
    mutating func observe(_ camera: CoverageCamera, visibility: some VisibilityTesting) -> FrameObservation {
        noteCamera(camera)
        var distances: [Float] = []
        var central: [Float] = []
        var seen = 0
        var improved = false
        let right = reference?.right
        for surfel in surfels.values {
            guard let point = camera.project(surfel.centre) else {
                continue
            }
            let distance = simd_distance(camera.position, surfel.centre)
            distances.append(distance)
            if Self.isCentral(point, in: camera.intrinsics) {
                central.append(distance)
            }
            guard visibility.isVisible(point),
                  let bin = ViewClassifier.bin(of: surfel, from: camera.position, referenceRight: right)
            else {
                continue
            }
            seen += 1
            if addView(bin, of: surfel.key, sharpness: distance * 1000 / camera.intrinsics.fx) {
                improved = true
            }
        }
        // The distance hint is about what the camera aims at, not the far end of the wall.
        let aimed = central.isEmpty ? distances : central
        return FrameObservation(counted: improved, seenPatches: seen, medianDistance: Self.median(aimed))
    }

    /// In the middle half of the image, both ways.
    private static func isCentral(_ point: ProjectedPoint, in intrinsics: CameraIntrinsics) -> Bool {
        abs(point.pixel.x - intrinsics.cx) < Float(intrinsics.width) / 4
            && abs(point.pixel.y - intrinsics.cy) < Float(intrinsics.height) / 4
    }

    private static func median(_ values: [Float]) -> Float? {
        values.isEmpty ? nil : values.sorted()[values.count / 2]
    }
}
