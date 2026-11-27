extension SurfelMap {
    /// Totals over the surfels found so far.
    var summary: CoverageSummary {
        var summary = CoverageSummary(patchCount: surfels.count)
        for surfel in surfels.values {
            let surfelViews = views[surfel.key] ?? SurfelViews()
            let status = surfelViews.status(
                facesDown: surfel.facesDown, greenMillimetresPerPixel: greenMillimetresPerPixel)
            summary.area[status, default: 0] += surfel.area
            for (name, bin) in ViewBins.named where surfelViews.bins.contains(bin) {
                summary.binPatchCounts[name, default: 0] += 1
            }
            if surfelViews.onlyMissesBelow(facesDown: surfel.facesDown, greenMillimetresPerPixel: greenMillimetresPerPixel) {
                summary.missingBelowCount += 1
            }
        }
        return summary
    }

    /// The mesh coloured by the state of the surfel each triangle lies in.
    func overlay() -> [OverlayGeometry] {
        OverlayGeometry.make(from: triangles) { triangle in
            surfels[SurfelKey((triangle.a + triangle.b + triangle.c) / 3)].map(status(of:))
        }
    }

    /// Every surfel on the reference plane's strip; empty without a reference.
    var stripCells: [StripCell] {
        guard let reference else {
            return []
        }
        return surfels.values.map { StripCell(position: reference.project($0.centre), status: status(of: $0)) }
    }
}
