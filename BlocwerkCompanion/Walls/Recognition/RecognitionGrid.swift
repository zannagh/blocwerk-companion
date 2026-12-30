import CoreGraphics

/// Which holds lie near which: 1,200 holds are not held against each other one by one. A hold is in every cell it
/// touches, so one large hold does not make the cells of all others large.
struct RecognitionGrid: Sendable {
    private var cells: [SIMD2<Int>: [Int]] = [:]
    private let side: Double

    init(side: Double) {
        self.side = side
    }

    mutating func insert(_ id: Int, _ bounds: CGRect) {
        for cell in touched(bounds) where cells[cell]?.contains(id) != true {
            cells[cell, default: []].append(id)
        }
    }

    func ids(in bounds: CGRect) -> Set<Int> {
        touched(bounds).reduce(into: []) { $0.formUnion(cells[$1] ?? []) }
    }

    private func touched(_ bounds: CGRect) -> [SIMD2<Int>] {
        guard !bounds.isNull else {
            return []
        }
        let across = Int((bounds.minX / side).rounded(.down))...Int((bounds.maxX / side).rounded(.down))
        let down = Int((bounds.minY / side).rounded(.down))...Int((bounds.maxY / side).rounded(.down))
        return across.flatMap { x in down.map { SIMD2(x, $0) } }
    }
}
