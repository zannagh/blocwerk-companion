import simd

/// Which parts of the surface around the climber have been seen, from where and how sharply.
/// Surfels appear as the mesh grows; nothing has to be set up first. Pure value logic: the phone
/// feeds it the ARKit mesh and frames, the mock scan its revealed synthetic mesh and path.
struct SurfelMap: Equatable, Sendable {
    /// A phone can be held at least this far above the floor, in metres, arms up.
    static let reachAboveFloor: Float = 2
    /// Without floor mesh, the floor is taken this far below the lowest camera seen.
    static let cameraAboveFloor: Float = 1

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
    /// The wall: its surfaces and the surfels on them (`WallModelBuilder`).
    private(set) var wall = WallModel()
    /// The surfels that make up the wall. The percentage, the strip, the hints and the overlay
    /// use only these.
    private(set) var counted: Set<SurfelKey> = []
    private(set) var reference: ReferencePlane?
    /// Camera heights seen so far, in world y. ARKit's y = 0 is where the session started (about
    /// chest height), not the floor.
    private(set) var highestCamera: Float?
    private(set) var lowestCamera: Float?
    private(set) var focalLength: Float?
    /// The floor's height from ARKit's floor-classified mesh, if there is some.
    private(set) var meshFloor: Float?
    var greenMillimetresPerPixel = CoverageRules.greenMillimetresPerPixel

    /// Replaces the surface with the current mesh; views of surfels that still exist are kept.
    mutating func setMesh(_ mesh: MeshSnapshot) {
        self.mesh = mesh
        triangles = MeshSurface.triangles(of: mesh)
        let samples = triangles.flatMap { $0.samples(spacing: CoverageRules.surfelSize / 2) }
        surfels = SurfelBuilder.surfels(from: samples)
        walls = MeshSurface.staticKeys(of: mesh)
        meshFloor = MeshSurface.floorHeight(of: mesh)
        refreshSets()
    }

    /// The surface from samples alone, all of it taken as wall.
    mutating func setSurface(_ samples: [SurfaceSample]) {
        surfels = SurfelBuilder.surfels(from: samples)
        walls = Set(surfels.keys)
        refreshSets()
    }

    /// The wall model is rebuilt only when the direction turns by more than 10°: the automatic
    /// reference moves a little with almost every frame, and a rebuild costs tens of milliseconds.
    mutating func setReference(_ plane: ReferencePlane?) {
        let turned = Self.turned(from: reference, to: plane)
        reference = plane
        if turned {
            refreshWall()
        }
    }

    private static func turned(from old: ReferencePlane?, to new: ReferencePlane?) -> Bool {
        guard let old, let new else {
            return (old == nil) != (new == nil)
        }
        let a = SIMD2(old.direction.x, old.direction.z)
        let b = SIMD2(new.direction.x, new.direction.z)
        guard simd_length(a) > 1e-3, simd_length(b) > 1e-3 else {
            return true
        }
        return simd_dot(simd_normalize(a), simd_normalize(b)) < cos(Float.pi / 18)
    }

    func status(of surfel: Surfel) -> CoverageStatus {
        let surfelViews = views[surfel.key] ?? SurfelViews()
        return surfelViews.status(
            facesDown: needsUnderside(surfel), greenMillimetresPerPixel: greenThreshold(for: surfel),
            isConfined: isRelaxed(surfel))
    }

    /// Faces down and is high enough above the floor to be filmed from below.
    func needsUnderside(_ surfel: Surfel) -> Bool {
        surfel.facesDown && surfel.centre.y - (wall.floor ?? floorHeight) >= CoverageRules.undersideClearance
    }

    /// No room for a second angle (confined): one sharp view is enough. Surfels out of reach
    /// above the phone get a looser sharpness instead (`greenThreshold`).
    func isRelaxed(_ surfel: Surfel) -> Bool {
        confined.contains(surfel.key)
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

    /// The floor: from the floor mesh, else a metre below the lowest camera, else the lowest
    /// surface.
    var floorHeight: Float {
        meshFloor ?? lowestCamera.map { $0 - Self.cameraAboveFloor } ?? surfels.values.map(\.centre.y).min() ?? 0
    }

    /// The highest a phone can be held: the highest seen, or arms up above the floor.
    var phoneHeight: Float {
        max(highestCamera ?? -.infinity, floorHeight + Self.reachAboveFloor)
    }

    mutating func noteCamera(_ camera: CoverageCamera) {
        highestCamera = max(highestCamera ?? camera.position.y, camera.position.y)
        lowestCamera = min(lowestCamera ?? camera.position.y, camera.position.y)
        focalLength = camera.intrinsics.fx
    }

    /// - Returns: whether the view improved anything.
    mutating func addView(_ view: ViewSample, of surfel: Surfel, focalLength: Float, isSteady: Bool = true) -> Bool {
        views[surfel.key, default: SurfelViews()].add(
            view, millimetresPerPixel: view.millimetresPerPixel(focalLength: focalLength),
            greenMillimetresPerPixel: greenThreshold(for: surfel), isSteady: isSteady)
    }

    private mutating func refreshSets() {
        confined = ConfinedSurfels.find(in: surfels, walls: walls)
        refreshWall()
    }

    private mutating func refreshWall() {
        wall = WallModelBuilder.build(
            surfels, reference: reference, lowestCamera: lowestCamera, highestCamera: highestCamera)
        counted = wall.counted
    }
}
