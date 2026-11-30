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

    /// - Parameter focus: the parts the stage is about; when none of them is weak, any part.
    static func target(
        in map: SurfelMap, camera: CoverageCamera, previous: HintTarget?, focus: TargetFocus = .anywhere
    ) -> HintTarget? {
        var groups = weakCells(in: map, camera: camera, focus: focus)
        if focus != .anywhere, groups.isEmpty {
            groups = weakCells(in: map, camera: camera, focus: .anywhere)
        }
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

    /// The weak part of the wall nearest the camera, anywhere on the wall: for the stall coach.
    /// - Parameter needs: only cells lacking one of these count; nil takes any.
    static func nearest(in map: SurfelMap, camera: CoverageCamera, needs: Set<HintNeed>? = nil) -> HintTarget? {
        let groups = weakCells(in: map, camera: camera, focus: .anywhere, reach: TargetFocus.specialAreas.reach)
            .filter { needs?.contains($0.key.need) ?? true }
        let closest = groups.compactMap { group, cells in
            cells.map { (group, $0, simd_distance($0.surfel.centre, camera.position)) }.min { $0.2 < $1.2 }
        }.min { $0.2 < $1.2 }
        guard let (group, cell, _) = closest, let cells = groups[group] else {
            return nil
        }
        let around = cells.filter { simd_distance($0.surfel.centre, cell.surfel.centre) <= radius }
        return makeTarget(group, cells: around.map { Cell(surfel: $0.surfel, weight: $0.weight) }, map: map)
            ?? makeTarget(group, cells: cells, map: map)
    }

    /// Whether the part a target points at still lacks what it named, anywhere within reach.
    static func isWeak(_ target: HintTarget, in map: SurfelMap, camera: CoverageCamera) -> Bool {
        let group = Group(segment: target.segment, need: target.need)
        let area = weakCells(in: map, camera: camera, focus: .anywhere, reach: TargetFocus.specialAreas.reach)[group]?
            .reduce(Float(0)) { $0 + $1.surfel.area } ?? 0
        return area >= minimumArea
    }

    /// Square metres of the focused parts that are not green yet, anywhere on the wall.
    static func weakArea(in map: SurfelMap, camera: CoverageCamera, focus: TargetFocus) -> Float {
        weakCells(in: map, camera: camera, focus: focus, reach: .infinity).values
            .reduce(0) { total, cells in cells.reduce(total) { $0 + $1.surfel.area } }
    }

    private static func weakCells(
        in map: SurfelMap, camera: CoverageCamera, focus: TargetFocus, reach: Float? = nil
    ) -> [Group: [Cell]] {
        let reach = reach ?? focus.reach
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
            let confined = map.isRelaxed(surfel)
            guard status != .green,
                  let need = HintNeed(
                      views: map.views[key] ?? SurfelViews(), facesDown: map.needsUnderside(surfel),
                      greenMillimetresPerPixel: map.greenThreshold(for: surfel), isConfined: confined),
                  focus.includes(kind: map.wall.segments[segment].kind, need: need, isConfined: confined)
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
        let confined = near.reduce(Float(0)) { $0 + (map.isRelaxed($1.surfel) ? $1.surfel.area : 0) }
        return HintTarget(
            segment: group.segment, kind: segment.kind, need: group.need, centre: centre,
            normal: segment.normal, area: area, isConfined: confined * 2 > area)
    }
}
