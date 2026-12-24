import CoreGraphics

/// The boundary of a raster's solid cells as an outline: marching squares on the cells' centres, then thinned out
/// (Douglas-Peucker). The Swift twin of the web editor's `shape-brush.js`.
enum OutlineTrace {
    static let maxPoints = 120

    /// The longest closed boundary, in points on the screen.
    static func longest(in grid: OutlineRaster) -> [CGPoint]? {
        let links = links(in: grid)
        var seen = Array(repeating: false, count: links.count / 2)
        var best: [Int] = []
        for start in seen.indices where links[start * 2] >= 0 && !seen[start] {
            var loop: [Int] = []
            var previous = -1, current = start
            while current >= 0, !seen[current] {
                seen[current] = true
                loop.append(current)
                let next = links[current * 2] != previous ? links[current * 2] : links[current * 2 + 1]
                previous = current
                current = next
            }
            if loop.count > best.count {
                best = loop
            }
        }
        return best.isEmpty ? nil : best.map { position($0, in: grid) }
    }

    /// For each cell edge the boundary crosses (2 per cell: right, below), the two it is joined to.
    private static func links(in grid: OutlineRaster) -> [Int] {
        var links = Array(repeating: -1, count: grid.width * grid.height * 4)
        func link(_ p: Int, _ q: Int) {
            links[p * 2 + (links[p * 2] < 0 ? 0 : 1)] = q
            links[q * 2 + (links[q * 2] < 0 ? 0 : 1)] = p
        }
        for row in 0..<(grid.height - 1) {
            for column in 0..<(grid.width - 1) {
                let at = row * grid.width + column
                let a = grid.mask[at], b = grid.mask[at + 1], c = grid.mask[at + grid.width + 1], d = grid.mask[at + grid.width]
                if a == b, b == c, c == d {
                    continue
                }
                let top = 2 * at, bottom = 2 * (at + grid.width), left = 2 * at + 1, right = 2 * (at + 1) + 1
                if a != b, b != c, c != d {
                    // Two solid corners that only touch are not joined: each is cut off on its own.
                    if a {
                        link(top, left)
                        link(right, bottom)
                    } else {
                        link(top, right)
                        link(left, bottom)
                    }
                    continue
                }
                let crossed = [(a != b, top), (b != c, right), (c != d, bottom), (d != a, left)].filter(\.0).map(\.1)
                link(crossed[0], crossed[1])
            }
        }
        return links
    }

    private static func position(_ id: Int, in grid: OutlineRaster) -> CGPoint {
        let at = id >> 1
        let column = CGFloat(at % grid.width), row = CGFloat(at / grid.width)
        return id & 1 == 0
            ? CGPoint(x: grid.origin.x + (column + 1) * grid.cell, y: grid.origin.y + (row + 0.5) * grid.cell)
            : CGPoint(x: grid.origin.x + (column + 0.5) * grid.cell, y: grid.origin.y + (row + 1) * grid.cell)
    }

    /// The loop with as few points as the tolerance allows, at most `maxPoints`, and never crossing itself; nil when
    /// there is no such outline.
    static func simplified(_ loop: [CGPoint], cell: CGFloat) -> [CGPoint]? {
        var tolerance = cell * 0.6
        var out = thinned(loop, tolerance: tolerance)
        while out.count > maxPoints {
            tolerance *= 1.4
            out = thinned(loop, tolerance: tolerance)
        }
        var tries = 0
        while tries < 6, !OutlineGeometry.isSimple(out) {
            tries += 1
            tolerance /= 1.25
            out = thinned(loop, tolerance: tolerance)
        }
        return out.count >= 3 && out.count <= maxPoints * 3 / 2 && OutlineGeometry.isSimple(out) ? out : nil
    }

    /// Douglas-Peucker on a closed loop, split at the point farthest from the first.
    static func thinned(_ points: [CGPoint], tolerance: CGFloat) -> [CGPoint] {
        var far = 0
        for index in points.indices where OutlineGeometry.distance(points[index], points[0]) > OutlineGeometry.distance(points[far], points[0]) {
            far = index
        }
        let ring = points + [points[0]]
        var keep = Array(repeating: false, count: ring.count)
        keep[0] = true
        keep[far] = true
        thin(ring, 0, far, tolerance, &keep)
        thin(ring, far, points.count, tolerance, &keep)
        return points.indices.filter { keep[$0] }.map { points[$0] }
    }

    private static func thin(_ points: [CGPoint], _ from: Int, _ to: Int, _ tolerance: CGFloat, _ keep: inout [Bool]) {
        var stack = [(from, to)]
        while let (a, b) = stack.popLast() {
            var worst: CGFloat = -1, index = -1
            for k in (a + 1)..<max(b, a + 1) {
                let distance = OutlineGeometry.distance(points[k], toSegment: points[a], points[b])
                if distance > worst {
                    worst = distance
                    index = k
                }
            }
            if index >= 0, worst > tolerance {
                keep[index] = true
                stack += [(a, index), (index, b)]
            }
        }
    }
}
