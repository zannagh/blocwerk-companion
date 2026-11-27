import simd

/// Gathers surface samples inside the wall box into 10 cm patches.
enum PatchBuilder {
    static func patches(
        from samples: [SurfaceSample], in box: WallBox, size: Float = CoverageRules.patchSize
    ) -> [PatchKey: CoveragePatch] {
        var sums: [PatchKey: (position: SIMD3<Float>, normal: SIMD3<Float>, area: Float)] = [:]
        for sample in samples where counts(sample, in: box) {
            let local = box.local(sample.position)
            let key = PatchKey(
                x: Int32((local.x / size).rounded(.down)),
                y: Int32((local.y / size).rounded(.down)),
                z: Int32((local.z / size).rounded(.down)))
            var sum = sums[key] ?? (.zero, .zero, 0)
            sum.position += sample.position * sample.area
            sum.normal += sample.normal * sample.area
            sum.area += sample.area
            sums[key] = sum
        }
        var result: [PatchKey: CoveragePatch] = [:]
        for (key, sum) in sums where sum.area > 0 && simd_length(sum.normal) > 0 {
            let centre = sum.position / sum.area
            let local = box.local(centre)
            result[key] = CoveragePatch(
                key: key, centre: centre, normal: simd_normalize(sum.normal), area: sum.area,
                wallPosition: SIMD2<Float>(local.x, local.y))
        }
        return result
    }

    /// Inside the box, and not floor or mats in front of the wall.
    static func counts(_ sample: SurfaceSample, in box: WallBox) -> Bool {
        guard box.contains(sample.position) else {
            return false
        }
        let height = box.local(sample.position).y
        if height < CoverageRules.floorMargin {
            return false
        }
        return !(sample.normal.y > CoverageRules.matNormal && height < CoverageRules.matHeight)
    }
}
