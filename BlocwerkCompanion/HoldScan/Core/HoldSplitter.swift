import Foundation
import simd

/// Cuts a hold off from the neighbours it touches. Where two holds meet, the surface bends inward and the connection is
/// narrow: the cheapest line between the hold in the middle and what runs into the side of the box lies there.
///
/// Only a clear case is cut. A hold may have deep creases of its own, so each line has to be a crease, to run low over
/// the wall, where a groove in a hold does not reach, and to be the only such crease between the hold and the side.
struct HoldSplitter {
    /// An edge costs its length, and less the more it bends inward: a third for each so many degrees.
    private static let easeDegrees: Float = 15
    /// The line stays below this share of the hold's height. Hold 2 of 1 January 2027: 0.43 and 0.17.
    private static let highestLine: Float = 0.55
    /// Another crease this many times as long as the line, or shorter, could as well be where the holds meet.
    private static let rivalLength: Float = 1.5
    /// A crease is round in a model: what is this near belongs to the same one. Metres.
    private static let creaseWidth: Float = 0.008
    /// The hold keeps at least this share of the surface.
    private static let leastRest: Float = 0.2
    /// The cut through the side of the box is exact; this is for rounding.
    private static let rounding: Float = 0.0001

    /// A mesh with more triangles is not split, so that the work has an end. Four scans of 1 January 2027 had up to
    /// 6,100 above the wall. A long hold without a crease, tried at three heights, took about 3 s at this size on a Mac
    /// and 8 s at 38,000.
    static let mostTriangles = 25_000

    private let mesh: HoldMesh
    private let width: Float
    private let centres: [SIMD3<Float>]
    private let edges: [SurfaceEdge]
    private let middle: Set<Int>
    private let side: Set<Int>

    /// - Parameter mesh: one connected piece in the hold's own axes, cut off at the sides of the box.
    /// - Returns: the hold without its neighbours, nil when it is not clear where they part, the mesh has too many
    ///   triangles or the computation was stopped.
    static func split(_ mesh: HoldMesh, width: Float, mostTriangles: Int = mostTriangles) -> HoldMesh? {
        guard mesh.triangleCount <= mostTriangles, !Task.isCancelled else {
            return nil
        }
        let hold = HoldSplitter(mesh, width: width).split()
        // A stopped search has no answer to give.
        guard !Task.isCancelled, let hold, !HoldCutter.reachesSide(hold, width: width) else {
            return nil
        }
        return hold
    }

    private init(_ mesh: HoldMesh, width: Float) {
        self.mesh = mesh
        self.width = width
        let triangles = 0..<mesh.triangleCount
        let centres = triangles.map { mesh.corners(ofTriangle: $0).reduce(SIMD3.zero, +) / 3 }
        let limit = width / 2 - Self.rounding
        let side = Set(triangles.filter { triangle in
            mesh.corners(ofTriangle: triangle).contains { max(abs($0.x), abs($0.y)) > limit }
        })
        self.centres = centres
        self.side = side
        // What the climber marked lies round the middle of the box.
        middle = Set(triangles.filter { simd_length(SIMD2(centres[$0].x, centres[$0].y)) < width * 0.08 })
            .subtracting(side)
        edges = SurfaceEdge.all(in: mesh)
    }

    private func split() -> HoldMesh? {
        let all = Set(0..<mesh.triangleCount)
        guard let near = nearPart(of: all, from: middle, to: side) else {
            return nil
        }
        let neighbours = neighbours(in: pieces(of: all.subtracting(near)))
        let rest = neighbours.reduce(all) { $0.subtracting($1) }
        // A scrap of a neighbour that hung on it by a single point belongs to nothing any more.
        let hold = middlePiece(of: rest)
        let top = hold.map { centres[$0].z }.max() ?? 0
        guard !neighbours.isEmpty, neighbours.allSatisfy({ isClear($0, beside: hold, top: top) }),
              area(hold) >= Self.leastRest * area(all)
        else {
            return nil
        }
        return mesh.keeping(triangles: hold.sorted())
    }

    /// What runs into the side. A small part the line goes round goes with the neighbour it touches, as a splinter of it;
    /// one that touches only the hold, like the bottom of a bolt hole, is the hold's.
    private func neighbours(in pieces: [Set<Int>]) -> [Set<Int>] {
        var neighbours = pieces.filter { !$0.isDisjoint(with: side) }
        for part in pieces where part.isDisjoint(with: side) {
            let touched = Set(edges.flatMap { edge in
                part.contains(edge.first) ? [edge.second] : part.contains(edge.second) ? [edge.first] : []
            })
            if let index = neighbours.firstIndex(where: { !$0.isDisjoint(with: touched) }) {
                neighbours[index].formUnion(part)
            }
        }
        return neighbours
    }

    private func isClear(_ neighbour: Set<Int>, beside hold: Set<Int>, top: Float) -> Bool {
        let line = CreaseLine(edges: edges, between: hold, and: neighbour)
        guard line.isCrease, line.highest <= Self.highestLine * top else {
            return false
        }
        let atLine = Set(centres.indices.filter { triangle in
            line.middles.contains { simd_distance($0, centres[triangle]) < Self.creaseWidth }
        })
        return !hasRival(to: line, in: hold, from: middle, to: atLine.intersection(hold))
            && !hasRival(to: line, in: neighbour, from: atLine.intersection(neighbour), to: side)
    }

    /// Whether another crease parts this region between the two groups.
    private func hasRival(to line: CreaseLine, in region: Set<Int>, from start: Set<Int>, to end: Set<Int>) -> Bool {
        let (start, end) = (start.intersection(region), end.intersection(region))
        guard start.isDisjoint(with: end), let near = nearPart(of: region, from: start, to: end) else {
            return false
        }
        let other = CreaseLine(edges: edges, between: near, and: region.subtracting(near))
        return other.isCrease && other.length <= Self.rivalLength * line.length
    }

    /// The part of a region on the start's side of the cheapest line; nil when there is nothing to part.
    private func nearPart(of region: Set<Int>, from start: Set<Int>, to end: Set<Int>) -> Set<Int>? {
        guard !start.isEmpty, !end.isEmpty else {
            return nil
        }
        var network = FlowNetwork(nodes: mesh.triangleCount)
        for edge in edges where region.contains(edge.first) && region.contains(edge.second) {
            // In millimetres, never nothing: an edge that is free would be cut anywhere.
            let cost = max(0.001, edge.length * 1000 * exp(-max(0, edge.bend) / Self.easeDegrees))
            network.join(edge.first, edge.second, capacity: cost)
        }
        let near = network.sourceSide(from: start.sorted(), to: end.sorted())
        return region.filter { near[$0] }
    }

    private func pieces(of region: Set<Int>) -> [Set<Int>] {
        var next: [Int: [Int]] = [:]
        for edge in edges where region.contains(edge.first) && region.contains(edge.second) {
            next[edge.first, default: []].append(edge.second)
            next[edge.second, default: []].append(edge.first)
        }
        var left = region
        var pieces: [Set<Int>] = []
        while let first = left.popFirst() {
            var piece: Set<Int> = [first]
            var open = [first]
            while let triangle = open.popLast() {
                for other in next[triangle] ?? [] where left.remove(other) != nil {
                    piece.insert(other)
                    open.append(other)
                }
            }
            pieces.append(piece)
        }
        return pieces
    }

    /// Of the parts connected by edges, the one with the most surface near the middle of the box.
    private func middlePiece(of region: Set<Int>) -> Set<Int> {
        let near = { (piece: Set<Int>) in
            area(piece.filter { simd_length(SIMD2(centres[$0].x, centres[$0].y)) < width / 4 })
        }
        return pieces(of: region).max { near($0) < near($1) } ?? []
    }

    private func area(_ triangles: Set<Int>) -> Float {
        triangles.reduce(0) { $0 + mesh.area(ofTriangle: $1) }
    }
}
