import simd

/// Which parts of the surface around the climber have been seen, from where and how sharply.
/// Surfels appear as the mesh grows; nothing has to be set up first. Pure value logic: the phone
/// feeds it the ARKit mesh and frames, the mock scan its revealed synthetic mesh and path.
struct SurfelMap: Equatable, Sendable {
    /// A phone can be held at least this high, in metres, before one has been seen higher.
    static let minimumPhoneHeight: Float = 2

    private(set) var surfels: [SurfelKey: Surfel] = [:]
    /// Kept by key, so views survive when the mesh is rebuilt.
    private(set) var views: [SurfelKey: SurfelViews] = [:]
    /// The mesh without floor faces, for colouring it.
    private(set) var triangles: [SurfaceTriangle] = []
    /// The mesh as last set, so a new capture can start from it.
    private(set) var mesh = MeshSnapshot()
    /// Surfels made of static surface: ARKit's wall and ceiling classes.
    private(set) var walls: Set<SurfelKey> = []
    /// Surfels without room in front of them for a frontal view, like the walls of an alcove.
    private(set) var confined: Set<SurfelKey> = []
    /// The surfels that make up the wall: near the reference plane and facing like it. The
    /// percentage, the strip, the hints and the overlay use only these.
    private(set) var counted: Set<SurfelKey> = []
    private(set) var reference: ReferencePlane?
    /// The highest the phone has been so far, in metres.
    private(set) var phoneHeight = SurfelMap.minimumPhoneHeight
    private(set) var focalLength: Float?
    /// The lowest point of the mesh, floor included.
    private(set) var floorHeight: Float = 0
    var greenMillimetresPerPixel = CoverageRules.greenMillimetresPerPixel

    /// Replaces the surface with the current mesh; views of surfels that still exist are kept.
    mutating func setMesh(_ mesh: MeshSnapshot) {
        self.mesh = mesh
        triangles = MeshSurface.triangles(of: mesh)
        let samples = triangles.flatMap { $0.samples(spacing: CoverageRules.surfelSize / 2) }
        surfels = SurfelBuilder.surfels(from: samples)
        walls = MeshSurface.staticKeys(of: mesh)
        floorHeight = mesh.vertices.map(\.y).min() ?? 0
        refreshSets()
    }

    /// The surface from samples alone, all of it taken as wall.
    mutating func setSurface(_ samples: [SurfaceSample]) {
        surfels = SurfelBuilder.surfels(from: samples)
        walls = Set(surfels.keys)
        floorHeight = samples.map(\.position.y).min() ?? 0
        refreshSets()
    }

    mutating func setReference(_ plane: ReferencePlane?) {
        reference = plane
        counted = WallSelection.counted(surfels, reference: plane)
    }

    func status(of surfel: Surfel) -> CoverageStatus {
        let surfelViews = views[surfel.key] ?? SurfelViews()
        return surfelViews.status(
            facesDown: surfel.facesDown, greenMillimetresPerPixel: greenThreshold(for: surfel),
            isConfined: isRelaxed(surfel))
    }

    /// No frontal view is possible: confined, or out of reach above the phone.
    func isRelaxed(_ surfel: Surfel) -> Bool {
        confined.contains(surfel.key) || SurfelReach.isOutOfReach(surfel, phoneHeight: phoneHeight, floor: floorHeight)
    }

    func greenThreshold(for surfel: Surfel) -> Float {
        guard let focalLength, SurfelReach.isOutOfReach(surfel, phoneHeight: phoneHeight, floor: floorHeight) else {
            return greenMillimetresPerPixel
        }
        let reachable = SurfelReach.reachableMillimetresPerPixel(surfel, phoneHeight: phoneHeight, focalLength: focalLength)
        return max(greenMillimetresPerPixel, reachable)
    }

    /// The counted surfels with their colours.
    var coloredSurfels: [ColoredSurfel] {
        counted.compactMap { surfels[$0] }.map { ColoredSurfel(surfel: $0, status: status(of: $0)) }
    }

    mutating func noteCamera(_ camera: CoverageCamera) {
        phoneHeight = max(phoneHeight, camera.position.y)
        focalLength = camera.intrinsics.fx
    }

    /// - Returns: whether the view improved anything.
    mutating func addView(_ bin: ViewBins, of key: SurfelKey, sharpness: Float) -> Bool {
        views[key, default: SurfelViews()].add(bin, millimetresPerPixel: sharpness)
    }

    private mutating func refreshSets() {
        confined = ConfinedSurfels.find(in: surfels, walls: walls)
        counted = WallSelection.counted(surfels, reference: reference)
    }
}
