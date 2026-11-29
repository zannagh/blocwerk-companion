extension SurfelMap {
    /// Totals over the counted surfels found so far.
    var summary: CoverageSummary {
        var summary = CoverageSummary(patchCount: counted.count)
        for surfel in counted.compactMap({ surfels[$0] }) {
            let surfelViews = views[surfel.key] ?? SurfelViews()
            let status = status(of: surfel)
            summary.area[status, default: 0] += surfel.area
            for (name, bin) in ViewBins.named where surfelViews.bins.contains(bin) {
                summary.binPatchCounts[name, default: 0] += 1
            }
            if !isRelaxed(surfel), surfelViews.onlyMissesBelow(facesDown: needsUnderside(surfel)) {
                summary.missingBelowCount += 1
            }
        }
        return summary
    }

    /// The counted part of the mesh in chunks of about a metre: coloured by surfel state, or
    /// in one tint before recording (`tinted`).
    func overlay(tinted: Bool = false) -> [OverlayChunk] {
        OverlayChunk.make(from: triangles) { triangle in
            let key = SurfelKey((triangle.a + triangle.b + triangle.c) / 3)
            guard counted.contains(key), let surfel = surfels[key] else {
                return nil
            }
            return tinted ? .wall : .coverage(status(of: surfel))
        }
    }

    /// The counted surfels drawn onto the reference plane, as a small image; nil without a
    /// reference.
    func strip() -> StripImage? {
        guard let reference else {
            return nil
        }
        let cells = coloredSurfels.map { StripCell(position: reference.project($0.surfel.centre), status: $0.status) }
        return StripImage(cells: cells)
    }
}

extension SurfelMap {
    /// The image cells the wall shows in, seen through one frame.
    func wallMask(from camera: CoverageCamera, visibility: some VisibilityTesting) -> WallMask {
        var mask = WallMask()
        for key in counted {
            guard let surfel = surfels[key], let point = camera.project(surfel.centre), visibility.isVisible(point) else {
                continue
            }
            mask.mark(point, in: camera.intrinsics)
        }
        return mask
    }
}
