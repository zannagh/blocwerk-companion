extension SurfelMap {
    /// Totals over the counted surfels found so far.
    var summary: CoverageSummary {
        var summary = CoverageSummary(patchCount: counted.count)
        summary.wallAngle = wall.mainAngle
        for surfel in counted.compactMap({ surfels[$0] }) {
            let surfelViews = views[surfel.key] ?? SurfelViews()
            let status = status(of: surfel)
            summary.area[status, default: 0] += surfel.area
            if surfelViews.hasSharpView {
                summary.sharpArea += surfel.area
            }
            if isMainSurface(surfel) {
                summary.mainArea += surfel.area
                summary.mainSharpArea += surfelViews.hasSharpView ? surfel.area : 0
                summary.mainGreenArea += status == .green ? surfel.area : 0
            }
            for (name, bin) in ViewBins.named where surfelViews.bins.contains(bin) {
                summary.binPatchCounts[name, default: 0] += 1
            }
            if !isRelaxed(surfel), surfelViews.onlyMissesBelow(facesDown: needsUnderside(surfel)) {
                summary.missingBelowCount += 1
            }
        }
        return summary
    }

    /// Part of the wall or an overhang, not in a recess: what the close strips cover.
    func isMainSurface(_ surfel: Surfel) -> Bool {
        guard let kind = wall.segment(of: surfel.key)?.kind else {
            return false
        }
        return (kind == .wall || kind == .overhang) && !isRelaxed(surfel)
    }

    /// The counted part of the mesh in chunks of about a metre: coloured by surfel state, or
    /// all in one `tint`.
    func overlay(tint: OverlayTone? = nil) -> [OverlayChunk] {
        OverlayChunk.make(from: triangles) { triangle in
            let key = SurfelKey((triangle.a + triangle.b + triangle.c) / 3)
            guard counted.contains(key), let surfel = surfels[key] else {
                return nil
            }
            return tint ?? .coverage(status(of: surfel))
        }
    }

    /// The counted surfels drawn onto the reference plane, as a small image; nil without a
    /// reference.
    func strip(tint: OverlayTone? = nil) -> StripImage? {
        guard let reference else {
            return nil
        }
        let cells = coloredSurfels.map { StripCell(position: reference.project($0.surfel.centre), status: $0.status) }
        return StripImage(cells: cells, tint: tint)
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
