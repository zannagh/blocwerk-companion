import CoreGraphics

/// Finds places for the pills of a floor: none lies over another or over a dot that can be tapped. The longest version
/// that fits is used, else none. As the website's `gym-map-draw.js`.
struct GymMapWords {
    let viewport: GymMapViewport
    /// The width of a line as it will be drawn.
    let width: (GymMapText) -> CGFloat
    /// The part of the floor that shows, where a section's words have to stay inside it.
    var shown: CGRect?
    /// The part of the screen that no pill leaves (`frame`): one sticking out over its section's edge moves in from it.
    var canvas: CGRect?

    /// The place of the first version that fits over nothing in `taken`, in the website's order: with its number inside the
    /// shape; with it sticking out, but only where it enters none of `others` (the other sections' rings on the screen), so
    /// that no number is read as theirs; the name alone inside, then sticking out; last the number alone. Nil when none does.
    func place(
        _ versions: [[GymMapText]], inside points: [CGPoint], others: [[CGPoint]] = [], taken: inout [CGRect]
    ) -> GymMapWord? {
        let spots = spots(in: points)
        let ring = points.map(viewport.screen)
        // A name cut to the canvas stays inside the part that shows.
        let ways = shown == nil ? [false, true] : [false]
        let passes = [Self.isCounted, Self.isNameAlone, Self.isNumberAlone].flatMap { kind in
            ways.flatMap { isLoose in versions.filter(kind).map { (lines: $0, isLoose: isLoose) } }
        }
        for (lines, isLoose) in passes {
            let groups = layout(lines)
            let size = GymMapTextGroup.size(of: groups)
            let half = CGSize(width: size.width / 2 + 1, height: size.height / 2 + 1)
            let rivals = isLoose && Self.isCounted(lines) ? others : []
            for at in spots {
                let spot = isLoose ? movedIn(at, half: half) : at
                let word = GymMapWord(
                    groups: groups, spot: spot, half: half, ring: isLoose ? nil : points, isLoose: isLoose, fades: true)
                let box = word.box(in: viewport)
                // A hair more than the frame: what the way to the floor's units and back may lose.
                let isOn = canvas?.insetBy(dx: -0.01, dy: -0.01).contains(box) != false
                if isLoose || Self.isWithin(ring, box), isOn, !taken.contains(where: box.intersects),
                    !rivals.contains(where: { GymMapGeometry.meets($0, box) }) {
                    taken.append(box)
                    return word
                }
            }
        }
        return nil
    }

    /// The sections' words, then the floor's labels where they are still free.
    func search(_ picture: GymMapPicture, taken: [CGRect], isNamed: Bool = true) -> [GymMapWord] {
        var taken = taken
        let patches = Self.openPatch(of: picture).map { [$0] } ?? picture.patches
        var found = patches.compactMap { patch -> GymMapWord? in
            let points = shown.map { GymMapGeometry.cut(patch.points, to: $0) } ?? patch.points
            guard isNamed, !patch.name.isEmpty || patch.count != nil, points.count > 2 else {
                return nil
            }
            let others = picture.patches.filter { $0.id != patch.id }.map { $0.points.map(viewport.screen) }
            return place(Self.versions(name: patch.name, count: patch.count), inside: points, others: others, taken: &taken)
        }
        for label in picture.labels {
            let line = GymMapText(text: label.text, size: 12.5, weight: 600, tone: .soft)
            let word = GymMapWord(
                groups: layout([line]), spot: CGPoint(x: label.x, y: label.y),
                half: CGSize(width: width(line) / 2 + 3, height: line.height / 2 + 1))
            let box = word.box(in: viewport)
            if !taken.contains(where: box.intersects), !isCrossed(box, in: picture) {
                taken.append(box)
                found.append(word)
            }
        }
        return found
    }

    /// Those of an earlier search that still fit while the view moves: they go with it.
    func stillFitting(_ words: [GymMapWord], in picture: GymMapPicture, taken: [CGRect]) -> [GymMapWord] {
        var taken = taken
        return words.filter { word in
            let box = word.box(in: viewport)
            let fits = !taken.contains(where: box.intersects)
                && (word.ring.map { Self.isWithin($0.map(viewport.screen), box) } ?? (word.isLoose || !isCrossed(box, in: picture)))
            if fits {
                taken.append(box)
            }
            return fits
        }
    }

    private func spots(in points: [CGPoint]) -> [CGPoint] {
        let box = GymMapGeometry.box(points)
        let first = GymMapGeometry.heart(points)
        var spots = [first]
        for i in 1..<12 {
            for j in 1..<12 {
                spots.append(CGPoint(x: box.minX + box.width * CGFloat(i) / 12, y: box.minY + box.height * CGFloat(j) / 12))
            }
        }
        return spots.sorted { hypot($0.x - first.x, $0.y - first.y) < hypot($1.x - first.x, $1.y - first.y) }
    }

    private static func isWithin(_ ring: [CGPoint], _ box: CGRect) -> Bool {
        let xs = [box.minX, box.midX, box.maxX]
        let rim = xs.flatMap { x in [box.minY, box.midY, box.maxY].map { CGPoint(x: x, y: $0) } }
            .filter { $0 != CGPoint(x: box.midX, y: box.midY) }
        return rim.allSatisfy { GymMapGeometry.contains(ring, $0) } && !ring.contains(where: box.contains)
    }

    /// Whether the outline or a wall runs through this box.
    private func isCrossed(_ box: CGRect, in picture: GymMapPicture) -> Bool {
        let lines = GymMapGeometry.edges(picture.outline ?? [], closed: true)
            + picture.walls.flatMap { GymMapGeometry.edges($0.points.map(\.cg), closed: false) }
        return lines.contains { line in
            let (a, b) = (viewport.screen(line.0), viewport.screen(line.1))
            let steps = max(1, Int((hypot(b.x - a.x, b.y - a.y) / 5).rounded(.up)))
            return (0...steps).contains { step in
                let t = CGFloat(step) / CGFloat(steps)
                return box.contains(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
            }
        }
    }
}
