import CoreGraphics

/// The web's scan zoom (`scan-zoom.js`) as plain maths: how strongly the scan shows at a zoom, which level is sharp
/// enough, and which tiles cover the visible part of the photo, a coarser level filling the gaps of a finer one. A
/// cropped panel photo is read through its crop: the tiles lie in a frame of the whole photo, placed so the crop
/// covers the shown one.
struct ScanTilePlan {
    let panel: ScanViewPanel

    /// Also load this share of the visible size on each side.
    static let pad: CGFloat = 0.2
    /// A level serves up to this many device pixels per its own pixel.
    static let sharp: CGFloat = 1.15

    var crop: CGRect {
        guard let c = panel.crop, c.count == 4, c[2] > 0, c[3] > 0 else {
            return CGRect(x: 0, y: 0, width: 1, height: 1)
        }
        return CGRect(x: c[0], y: c[1], width: c[2], height: c[3])
    }

    /// 0 below the fade's start, 1 from its end, smooth between.
    func strength(atZoom zoom: CGFloat) -> CGFloat {
        guard panel.fade.count == 2, panel.fade[1] > panel.fade[0] else {
            return zoom > 1 ? 1 : 0
        }
        let t = min(max((zoom - panel.fade[0]) / (panel.fade[1] - panel.fade[0]), 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// The same, counted from the zoom a photo opens at, so that it opens plain. However high that is, the scan is fully
    /// shown by the largest zoom there is (`scan-zoom.js`).
    func strength(atZoom zoom: CGFloat, openedAt base: CGFloat, most: CGFloat) -> CGFloat {
        guard panel.fade.count == 2, panel.fade[1] > panel.fade[0] else {
            return zoom > base ? 1 : 0
        }
        let end = min(panel.fade[1] * base, most)
        let start = min(panel.fade[0] * base, (base + end) / 2)
        let t = min(max((zoom - start) / (end > start ? end - start : 1), 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// The finest level needed for the shown photo laid out `shownWidth` points wide on a screen of `displayScale`.
    func level(shownWidth: CGFloat, displayScale: CGFloat) -> Int? {
        let levels = panel.levels.keys.compactMap(Int.init).sorted()
        let devicePerPhotoPixel = shownWidth / crop.width * displayScale / CGFloat(max(panel.width, 1))
        return levels.first { devicePerPhotoPixel <= CGFloat($0) * Self.sharp } ?? levels.last
    }

    /// The visible part of the shown photo (shares of it), padded, in pixels of the whole photo.
    func area(visible: CGRect) -> CGRect {
        let padded = visible.insetBy(dx: -visible.width * Self.pad, dy: -visible.height * Self.pad)
        let c = crop
        return CGRect(
            x: (c.minX + padded.minX * c.width) * CGFloat(panel.width),
            y: (c.minY + padded.minY * c.height) * CGFloat(panel.height),
            width: padded.width * c.width * CGFloat(panel.width),
            height: padded.height * c.height * CGFloat(panel.height))
    }

    /// The tiles to draw over `area`: the level's, and where it has none a coarser level's, down to level 1.
    func tiles(level: Int, area: CGRect) -> [ScanTile] {
        let levels = panel.levels.keys.compactMap(Int.init).filter { $0 <= level }.sorted(by: >)
        var gaps = [area]
        var out: [ScanTile] = []
        for l in levels {
            let names = panel.levels[String(l)] ?? [:]
            var wanted: [String: ScanTile] = [:]
            var next: [CGRect] = []
            for gap in gaps {
                for (name, rect) in places(level: l, in: gap) {
                    if let sha = names[name] {
                        wanted[name] = ScanTile(level: l, sha: sha, rect: rect)
                    } else {
                        next.append(gap.intersection(rect))
                    }
                }
            }
            out += wanted.values.sorted { ($0.rect.minY, $0.rect.minX) < ($1.rect.minY, $1.rect.minX) }
            gaps = next
        }
        return out.reversed()
    }

    /// Every tile place of the level over the area, whether the level has a tile there or not.
    func places(level: Int, in area: CGRect) -> [(String, CGRect)] {
        let span = CGFloat(panel.tile) / CGFloat(level)
        let width = CGFloat(panel.width), height = CGFloat(panel.height)
        guard span > 0, !area.isEmpty else {
            return []
        }
        var out: [(String, CGRect)] = []
        var row = max(0, Int((area.minY / span).rounded(.down)))
        while CGFloat(row) * span < min(area.maxY, height) {
            var col = max(0, Int((area.minX / span).rounded(.down)))
            while CGFloat(col) * span < min(area.maxX, width) {
                let x = CGFloat(col) * span, y = CGFloat(row) * span
                out.append(("\(col)_\(row)", CGRect(x: x, y: y, width: min(span, width - x), height: min(span, height - y))))
                col += 1
            }
            row += 1
        }
        return out
    }

    /// Where a rectangle of the whole photo (pixels) lies over the shown photo laid out at `size`.
    func layerRect(of rect: CGRect, in size: CGSize) -> CGRect {
        let c = crop
        let whole = CGSize(width: size.width / c.width, height: size.height / c.height)
        let kx = whole.width / CGFloat(max(panel.width, 1)), ky = whole.height / CGFloat(max(panel.height, 1))
        return CGRect(
            x: rect.minX * kx - c.minX * whole.width, y: rect.minY * ky - c.minY * whole.height,
            width: rect.width * kx, height: rect.height * ky)
    }
}
