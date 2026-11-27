import simd

/// Which parts of the wall have been seen, from where and how often. Pure value logic: the
/// phone feeds it the ARKit mesh and frames, the mock scan its synthetic wall and camera path.
struct CoverageMap: Equatable, Sendable {
    let box: WallBox
    private(set) var patches: [PatchKey: CoveragePatch] = [:]
    /// Kept by key, so views survive when the mesh is rebuilt.
    private(set) var views: [PatchKey: PatchViews] = [:]
    private var gate = ViewGate()

    init(box: WallBox) {
        self.box = box
    }

    /// Replaces the surface, for example after the mesh grew. Views of patches that still
    /// exist are kept.
    mutating func setSurface(_ samples: [SurfaceSample]) {
        patches = PatchBuilder.patches(from: samples, in: box)
    }

    /// Looks at the wall through one frame. Only a frame that moved or turned enough since the
    /// last counted one adds views.
    @discardableResult
    mutating func observe(_ camera: CoverageCamera, visibility: some VisibilityTesting) -> FrameObservation {
        var distances: [Float] = []
        var central: [Float] = []
        var seen: [(PatchKey, ViewBins)] = []
        for patch in patches.values {
            guard let point = camera.project(patch.centre) else {
                continue
            }
            let distance = simd_distance(camera.position, patch.centre)
            distances.append(distance)
            if Self.isCentral(point, in: camera.intrinsics) {
                central.append(distance)
            }
            guard visibility.isVisible(point),
                  let bin = ViewClassifier.bin(of: patch, from: camera.position, wallRight: box.right)
            else {
                continue
            }
            seen.append((patch.key, bin))
        }
        let counted = !seen.isEmpty && gate.admits(camera)
        if counted {
            for (key, bin) in seen {
                views[key, default: PatchViews()].add(bin)
            }
        }
        // The distance hint is about what the camera aims at, not the far end of the wall.
        let aimed = central.isEmpty ? distances : central
        return FrameObservation(counted: counted, seenPatches: seen.count, medianDistance: median(aimed))
    }

    func status(of patch: CoveragePatch) -> CoverageStatus {
        (views[patch.key] ?? PatchViews()).status(facesDown: patch.facesDown)
    }

    var summary: CoverageSummary {
        var summary = CoverageSummary(patchCount: patches.count)
        for patch in patches.values {
            let patchViews = views[patch.key] ?? PatchViews()
            summary.area[patchViews.status(facesDown: patch.facesDown), default: 0] += patch.area
            for (name, bin) in ViewBins.named where patchViews.bins.contains(bin) {
                summary.binPatchCounts[name, default: 0] += 1
            }
            if patchViews.onlyMissesBelow(facesDown: patch.facesDown) {
                summary.missingBelowCount += 1
            }
        }
        return summary
    }

    /// Every patch with its colour, in a stable order, for drawing.
    var coloredPatches: [ColoredPatch] {
        patches.values
            .map { ColoredPatch(patch: $0, status: status(of: $0)) }
            .sorted { ($0.patch.key.x, $0.patch.key.y, $0.patch.key.z) < ($1.patch.key.x, $1.patch.key.y, $1.patch.key.z) }
    }

    /// In the middle half of the image, both ways.
    private static func isCentral(_ point: ProjectedPoint, in intrinsics: CameraIntrinsics) -> Bool {
        abs(point.pixel.x - intrinsics.cx) < Float(intrinsics.width) / 4
            && abs(point.pixel.y - intrinsics.cy) < Float(intrinsics.height) / 4
    }

    private func median(_ values: [Float]) -> Float? {
        guard !values.isEmpty else {
            return nil
        }
        return values.sorted()[values.count / 2]
    }
}
