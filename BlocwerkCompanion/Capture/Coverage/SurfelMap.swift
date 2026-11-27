import simd

/// Which parts of the surface around the climber have been seen, from where and how sharply.
/// Surfels appear as the mesh grows; nothing has to be set up first. Pure value logic: the phone
/// feeds it the ARKit mesh and frames, the mock scan its revealed synthetic mesh and path.
struct SurfelMap: Equatable, Sendable {
    private(set) var surfels: [SurfelKey: Surfel] = [:]
    /// Kept by key, so views survive when the mesh is rebuilt.
    private(set) var views: [SurfelKey: SurfelViews] = [:]
    /// The mesh without floor faces, for colouring it.
    private(set) var triangles: [SurfaceTriangle] = []
    /// Surfels with surface in front of them closer than the shortest counting distance, like
    /// the walls of a narrow alcove: a frontal view is impossible there.
    private(set) var confined: Set<SurfelKey> = []
    var reference: ReferencePlane?
    var greenMillimetresPerPixel = CoverageRules.greenMillimetresPerPixel

    /// Replaces the surface with the current mesh; views of surfels that still exist are kept.
    mutating func setMesh(_ mesh: MeshSnapshot) {
        triangles = MeshSurface.triangles(of: mesh)
        setSurface(triangles.flatMap { $0.samples(spacing: CoverageRules.surfelSize / 2) })
    }

    mutating func setSurface(_ samples: [SurfaceSample]) {
        surfels = SurfelBuilder.surfels(from: samples)
        confined = ConfinedSurfels.find(in: surfels)
    }

    /// Looks at the surface through one frame and keeps what is new: a direction not seen
    /// before or a sharper view.
    @discardableResult
    mutating func observe(_ camera: CoverageCamera, visibility: some VisibilityTesting) -> FrameObservation {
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
            let sharpness = distance * 1000 / camera.intrinsics.fx
            if views[surfel.key, default: SurfelViews()].add(bin, millimetresPerPixel: sharpness) {
                improved = true
            }
        }
        // The distance hint is about what the camera aims at, not the far end of the wall.
        let aimed = central.isEmpty ? distances : central
        return FrameObservation(counted: improved, seenPatches: seen, medianDistance: Self.median(aimed))
    }

    func status(of surfel: Surfel) -> CoverageStatus {
        (views[surfel.key] ?? SurfelViews()).status(
            facesDown: surfel.facesDown, greenMillimetresPerPixel: greenMillimetresPerPixel,
            isConfined: confined.contains(surfel.key))
    }

    var coloredSurfels: [ColoredSurfel] {
        surfels.values.map { ColoredSurfel(surfel: $0, status: status(of: $0)) }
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
