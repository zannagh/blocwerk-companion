import simd

/// Picks the one part of the wall the hint points at: among the cells within reach that are not
/// green, grouped by wall part and by what they lack, the group that weighs most (worse colours,
/// more area, closer to where the camera looks). A target stays until another clearly beats it,
/// so the hint does not jump around.
enum TargetFinder {
    /// Only cells this close count, in metres.
    static let reach: Float = 4
    /// The marker covers the weak cells this close to the heaviest one, in metres.
    static let radius: Float = 1
    /// A new group has to weigh this many times the current one to take over.
    static let switchFactor: Float = 1.6
    /// Groups with less area than this are not worth a hint, in square metres.
    static let minimumArea: Float = 0.05

    private struct Group: Hashable {
        var segment: Int
        var need: HintNeed
    }

    private struct Cell {
        var surfel: Surfel
        var weight: Float
    }

    static func target(in map: SurfelMap, camera: CoverageCamera, previous: HintTarget?) -> HintTarget? {
        let groups = weakCells(in: map, camera: camera)
        let weights = groups.mapValues { cells in cells.reduce(0) { $0 + $1.weight } }
        guard var best = weights.max(by: { $0.value < $1.value })?.key else {
            return nil
        }
        if let previous {
            let kept = Group(segment: previous.segment, need: previous.need)
            if let weight = weights[kept], weight * switchFactor >= weights[best] ?? 0 {
                best = kept
            }
        }
        guard let cells = groups[best] else {
            return nil
        }
        return makeTarget(best, cells: cells, map: map)
    }

    private static func weakCells(in map: SurfelMap, camera: CoverageCamera) -> [Group: [Cell]] {
        var groups: [Group: [Cell]] = [:]
        for (key, segment) in map.wall.segmentOf {
            guard let surfel = map.surfels[key] else {
                continue
            }
            let offset = surfel.centre - camera.position
            let distance = simd_length(offset)
            guard distance < reach, distance > 0 else {
                continue
            }
            let status = map.status(of: surfel)
            guard status != .green,
                  let need = HintNeed(
                      views: map.views[key] ?? SurfelViews(), facesDown: map.needsUnderside(surfel),
                      greenMillimetresPerPixel: map.greenThreshold(for: surfel), isConfined: map.isRelaxed(surfel))
            else {
                continue
            }
            let angle = acos(simd_dot(offset / distance, camera.forward).clampedToUnit) * 180 / .pi
            let weight = Float(3 - status.rawValue) * surfel.area / (1 + angle / 20)
            groups[Group(segment: segment, need: need), default: []].append(Cell(surfel: surfel, weight: weight))
        }
        return groups
    }

    private static func makeTarget(_ group: Group, cells: [Cell], map: SurfelMap) -> HintTarget? {
        guard let heaviest = cells.max(by: { $0.weight < $1.weight }) else {
            return nil
        }
        let near = cells.filter { simd_distance($0.surfel.centre, heaviest.surfel.centre) <= radius }
        let area = near.reduce(Float(0)) { $0 + $1.surfel.area }
        guard area >= minimumArea else {
            return nil
        }
        let centre = near.reduce(SIMD3<Float>.zero) { $0 + $1.surfel.centre * $1.surfel.area } / area
        let segment = map.wall.segments[group.segment]
        return HintTarget(
            segment: group.segment, kind: segment.kind, need: group.need, centre: centre,
            normal: segment.normal, area: area)
    }
}
