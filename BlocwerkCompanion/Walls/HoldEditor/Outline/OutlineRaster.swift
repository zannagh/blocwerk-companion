import CoreGraphics

/// The grid the brush works in: an outline and a painted stroke drawn as solid cells, the stroke added or cut out. The
/// Swift twin of the web editor's `shape-raster.js`; `OutlineTrace` turns the kept cells back into an outline. In
/// points on the screen, so a cell is about as fine as what the eye sees.
struct OutlineRaster {
    /// One sample of the stroke: where the finger was and the brush's radius there.
    struct Dab: Equatable {
        var center: CGPoint
        var radius: CGFloat
    }

    static let maxCells: CGFloat = 256
    static let minimumCell: CGFloat = 0.75

    let cell: CGFloat
    let width: Int
    let height: Int
    let origin: CGPoint
    private(set) var mask: [Bool]

    /// A grid over the outline (and, when area is added, the stroke), with two empty cells all round so that every
    /// boundary closes.
    init(outline: [CGPoint], stroke: [Dab], subtracts: Bool) {
        // Not a CGRect: that keeps a size, whose rounding moves the grid by a last digit from the web's.
        var low = CGPoint(x: CGFloat.infinity, y: .infinity), high = CGPoint(x: -CGFloat.infinity, y: -.infinity)
        for dab in outline.map({ Dab(center: $0, radius: 0) }) + (subtracts ? [] : stroke) {
            low = CGPoint(x: min(low.x, dab.center.x - dab.radius), y: min(low.y, dab.center.y - dab.radius))
            high = CGPoint(x: max(high.x, dab.center.x + dab.radius), y: max(high.y, dab.center.y + dab.radius))
        }
        cell = max(max(high.x - low.x, high.y - low.y, 1) / Self.maxCells, Self.minimumCell)
        width = Int(((high.x - low.x) / cell).rounded(.up)) + 4
        height = Int(((high.y - low.y) / cell).rounded(.up)) + 4
        origin = CGPoint(x: low.x - 2 * cell, y: low.y - 2 * cell)
        mask = Array(repeating: false, count: width * height)
    }

    /// Fills the outline, even-odd, sampled at the cells' centres.
    mutating func fill(_ outline: [CGPoint]) {
        for row in 0..<height {
            let y = origin.y + (CGFloat(row) + 0.5) * cell
            var crossings: [CGFloat] = []
            var a = outline[outline.count - 1]
            for b in outline {
                if (a.y > y) != (b.y > y) {
                    crossings.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
                }
                a = b
            }
            crossings.sort()
            for pair in stride(from: 0, to: crossings.count - 1, by: 2) {
                let from = max(0, Int(((crossings[pair] - origin.x) / cell - 0.5).rounded(.up)))
                let to = min(width - 1, Int(((crossings[pair + 1] - origin.x) / cell - 0.5).rounded(.down)))
                if from <= to {
                    for column in from...to {
                        mask[row * width + column] = true
                    }
                }
            }
        }
    }

    /// Paints the stroke: a round-capped piece between each two samples.
    mutating func paint(_ stroke: [Dab], solid: Bool) {
        for index in stroke.indices {
            paint(from: stroke[index], to: stroke[min(index + 1, stroke.count - 1)], solid: solid)
        }
    }

    private mutating func paint(from a: Dab, to b: Dab, solid: Bool) {
        let r = max(a.radius, b.radius)
        let columns = span(min(a.center.x, b.center.x) - r, max(a.center.x, b.center.x) + r, from: origin.x, count: width)
        let rows = span(min(a.center.y, b.center.y) - r, max(a.center.y, b.center.y) + r, from: origin.y, count: height)
        let vx = b.center.x - a.center.x, vy = b.center.y - a.center.y
        let length = vx * vx + vy * vy
        for row in rows {
            let y = origin.y + (CGFloat(row) + 0.5) * cell
            for column in columns {
                let x = origin.x + (CGFloat(column) + 0.5) * cell
                let t = length > 0 ? min(max(((x - a.center.x) * vx + (y - a.center.y) * vy) / length, 0), 1) : 0
                let dx = x - (a.center.x + t * vx), dy = y - (a.center.y + t * vy)
                let radius = a.radius + (b.radius - a.radius) * t
                if dx * dx + dy * dy <= radius * radius {
                    mask[row * width + column] = solid
                }
            }
        }
    }

    /// Empties every cell whose centre lies beyond the frame.
    mutating func clear(beyond frame: CGRect) {
        for row in 0..<height {
            let y = origin.y + (CGFloat(row) + 0.5) * cell
            for column in 0..<width {
                let x = origin.x + (CGFloat(column) + 0.5) * cell
                if x < frame.minX || x > frame.maxX || y < frame.minY || y > frame.maxY {
                    mask[row * width + column] = false
                }
            }
        }
    }

    private func span(_ low: CGFloat, _ high: CGFloat, from start: CGFloat, count: Int) -> Range<Int> {
        let first = max(0, Int(((low - start) / cell).rounded(.down)))
        let last = min(count - 1, Int(((high - start) / cell).rounded(.up)))
        return first <= last ? first..<(last + 1) : 0..<0
    }

    /// Keeps only the connected part that covers most of what was solid before; false when nothing is left of it.
    mutating func keepMainPart(of original: [Bool]) -> Bool {
        var label = Array(repeating: 0, count: mask.count)
        var best = 0, bestScore = 0, next = 0
        var queue: [Int] = []
        for start in mask.indices where mask[start] && label[start] == 0 {
            next += 1
            var score = 0
            queue.removeAll(keepingCapacity: true)
            queue.append(start)
            label[start] = next
            var head = 0
            while head < queue.count {
                let at = queue[head]
                head += 1
                score += original[at] ? 1 : 0
                let column = at % width
                for near in [column > 0 ? at - 1 : -1, column < width - 1 ? at + 1 : -1, at - width, at + width]
                where near >= 0 && near < mask.count && mask[near] && label[near] == 0 {
                    label[near] = next
                    queue.append(near)
                }
            }
            if score > bestScore {
                bestScore = score
                best = next
            }
        }
        for index in mask.indices {
            mask[index] = best > 0 && label[index] == best
        }
        return best > 0
    }

    /// Fills every empty cell that the outside does not reach.
    mutating func fillHoles() {
        var outside = Array(repeating: false, count: mask.count)
        outside[0] = true
        var queue = [0]
        var head = 0
        while head < queue.count {
            let at = queue[head]
            head += 1
            let column = at % width, row = at / width
            for y in max(row - 1, 0)...min(row + 1, height - 1) {
                for x in max(column - 1, 0)...min(column + 1, width - 1) where !mask[y * width + x] && !outside[y * width + x] {
                    outside[y * width + x] = true
                    queue.append(y * width + x)
                }
            }
        }
        for index in mask.indices {
            mask[index] = !outside[index]
        }
    }
}
