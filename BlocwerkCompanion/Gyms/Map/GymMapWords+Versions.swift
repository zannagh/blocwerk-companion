import CoreGraphics

/// What a section's pill can say, and how much of it shows at a zoom.
extension GymMapWords {
    /// Points per unit of the floor up to which the pills are fully there, and from which they are gone, at the least.
    static let fadeFrom: CGFloat = 12
    static let fadeTo: CGFloat = 20

    /// The pills fade relative to the whole-floor view `whole` of the screen, as the web does: fully there up to
    /// max(12, 1.15 W), gone from max(20, 1.8 W). So the first view of any floor, on a phone or an iPad, shows them.
    static func alpha(scale: CGFloat, whole: CGFloat) -> CGFloat {
        let (from, to) = (max(fadeFrom, 1.15 * whole), max(fadeTo, 1.8 * whole))
        return min(1, max(0, (to - scale) / (to - from)))
    }

    /// The open section on the gym's map; its name shows in full at any zoom, and no other section's does, as on the web.
    /// The section page's map keeps all its names.
    static func openPatch(of picture: GymMapPicture) -> GymMapPatch? {
        picture.cutsNames ? nil : picture.patches.first { $0.id == picture.open }
    }

    /// Where a pill may stand: on the canvas and, on the gym's map, on the floor.
    static func frame(of picture: GymMapPicture, in size: CGSize, at viewport: GymMapViewport) -> CGRect {
        let canvas = CGRect(origin: .zero, size: size)
        guard !picture.cutsNames, let outline = picture.outline, outline.count > 2 else {
            return canvas
        }
        return canvas.intersection(GymMapGeometry.box(outline.map(viewport.screen)).insetBy(dx: -3, dy: -3))
    }

    /// The spot, moved so far that a pill on it stays in the frame. Only a spot that is in the frame itself: a section off the
    /// screen pulls no name in.
    func movedIn(_ spot: CGPoint, half: CGSize) -> CGPoint {
        let at = viewport.screen(spot)
        guard let canvas, canvas.contains(at), half.width * 2 <= canvas.width, half.height * 2 <= canvas.height else {
            return spot
        }
        let to = CGPoint(
            x: min(max(at.x, canvas.minX + half.width), canvas.maxX - half.width),
            y: min(max(at.y, canvas.minY + half.height), canvas.maxY - half.height))
        return to == at ? spot : viewport.floor(to)
    }

    static func alpha(of picture: GymMapPicture, scale: CGFloat) -> CGFloat {
        picture.cutsNames || openPatch(of: picture) != nil ? 1 : alpha(scale: scale, whole: picture.wholeScale)
    }

    /// The name on one line, on two, each with the number in a pill under it, then the name alone, then small; last the
    /// number alone.
    static func versions(name: String, count: String?) -> [[GymMapText]] {
        let words = name.split(separator: " ").map(String.init)
        var names: [[String]] = words.isEmpty ? [] : [[name]]
        if words.count > 1 {
            let half = (words.count + 1) / 2
            names.append([words[..<half].joined(separator: " "), words[half...].joined(separator: " ")])
        }
        let named = { (size: CGFloat) in
            names.map { $0.map { GymMapText(text: $0, size: size, weight: 700, group: "name") } }
        }
        guard let count else {
            return named(14) + named(11)
        }
        let number = GymMapText(text: count, size: 12, weight: 600, tone: .text, group: "count")
        return named(14).map { $0 + [number] } + named(14) + named(11) + [[number]]
    }

    /// What a version says: the name with its number, the name, or the number.
    static func isCounted(_ lines: [GymMapText]) -> Bool {
        lines.contains { $0.group == "count" } && lines.contains { $0.group != "count" }
    }

    static func isNameAlone(_ lines: [GymMapText]) -> Bool {
        !lines.contains { $0.group == "count" }
    }

    static func isNumberAlone(_ lines: [GymMapText]) -> Bool {
        !lines.contains { $0.group != "count" }
    }

    /// The lines as they are measured, in pills where they have a group.
    func layout(_ lines: [GymMapText]) -> [GymMapTextGroup] {
        var runs: [(group: String?, lines: [GymMapText])] = []
        for line in lines {
            if let group = line.group, runs.last?.group == group {
                runs[runs.count - 1].lines.append(line)
            } else {
                runs.append((line.group, [line]))
            }
        }
        return runs.map { run in
            let isPill = run.group != nil
            let (padX, padY) = isPill ? (GymMapTextGroup.padX, GymMapTextGroup.padY) : (0, 0)
            return GymMapTextGroup(
                lines: run.lines, isPill: isPill, width: (run.lines.map(width).max() ?? 0) + padX * 2,
                height: run.lines.reduce(0) { $0 + $1.height } + padY * 2)
        }
    }
}
