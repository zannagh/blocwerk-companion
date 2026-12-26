import CoreGraphics

/// Finds places for the words of a floor: none lies over another, over a dot or outside its section. The longest
/// version that fits is used, else none. As the website's `gym-map-draw.js`.
struct GymMapWords {
    let viewport: GymMapViewport
    /// The width of a line as it will be drawn.
    let width: (GymMapText) -> CGFloat
    /// The part of the floor that shows, where a section's words have to stay inside it.
    var shown: CGRect?

    /// The name on one line, on two, then alone, then small, each with what may stand under it; last a number alone.
    static func versions(name: String, more: [[String]]) -> [[GymMapText]] {
        let words = name.split(separator: " ").map(String.init)
        guard !words.isEmpty else {
            return []
        }
        let half = (words.count + 1) / 2
        var names = [[name]]
        if words.count > 1 {
            names.append([words[..<half].joined(separator: " "), words[half...].joined(separator: " ")])
        }
        let big = { GymMapText(text: $0, size: 14, weight: 700) }
        let under = { GymMapText(text: $0, size: 12, weight: 600, tone: .text) }
        var versions = more.flatMap { lines in names.map { $0.map(big) + lines.map(under) } }
        versions += names.map { $0.map(big) }
        versions += names.map { $0.map { GymMapText(text: $0, size: 11, weight: 700) } }
        if let least = more.last?.first {
            versions.append([GymMapText(text: least, size: 12, weight: 700)])
        }
        return versions
    }

    /// The place of the first version that fits inside the shape and over nothing in `taken`; nil when none does.
    func place(_ versions: [[GymMapText]], inside points: [CGPoint], taken: inout [CGRect]) -> GymMapWord? {
        let spots = spots(in: points)
        let ring = points.map(viewport.screen)
        for lines in versions {
            let size = CGSize(width: lines.map(width).max() ?? 0, height: lines.reduce(0) { $0 + $1.height })
            for isTurned in [false, true] {
                let half = CGSize(
                    width: (isTurned ? size.height : size.width) / 2 + 3, height: (isTurned ? size.width : size.height) / 2 + 2)
                for spot in spots {
                    let word = GymMapWord(lines: lines, spot: spot, isTurned: isTurned, half: half, ring: points)
                    let box = word.box(in: viewport)
                    if Self.isWithin(ring, box), !taken.contains(where: box.intersects) {
                        taken.append(box)
                        return word
                    }
                }
            }
        }
        return nil
    }

    /// The sections' words, then the floor's labels where they are still free.
    func search(_ picture: GymMapPicture, taken: [CGRect]) -> [GymMapWord] {
        var taken = taken
        var found = picture.patches.compactMap { patch -> GymMapWord? in
            let points = shown.map { GymMapGeometry.cut(patch.points, to: $0) } ?? patch.points
            guard !patch.name.isEmpty, points.count > 2 else {
                return nil
            }
            return place(Self.versions(name: patch.name, more: patch.more), inside: points, taken: &taken)
        }
        for label in picture.labels {
            let line = GymMapText(text: label.text, size: 12.5, weight: 600, tone: .soft)
            let word = GymMapWord(
                lines: [line], spot: CGPoint(x: label.x, y: label.y),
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
                && (word.ring.map { Self.isWithin($0.map(viewport.screen), box) } ?? !isCrossed(box, in: picture))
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
