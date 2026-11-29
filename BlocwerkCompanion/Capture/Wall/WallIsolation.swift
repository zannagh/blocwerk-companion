/// Drops pieces of the wall that touch no other part of it and are small: a shoe on the
/// mats, a bag, a reflection.
enum WallIsolation {
    static func dropSmallPieces(of assignment: inout [SurfelKey: Int], surfels: [SurfelKey: Surfel]) {
        var unvisited = Set(assignment.keys)
        while let seed = unvisited.first {
            unvisited.remove(seed)
            var piece = [seed]
            var head = 0
            while head < piece.count {
                let key = piece[head]
                head += 1
                for neighbour in key.neighbours where unvisited.contains(neighbour) {
                    unvisited.remove(neighbour)
                    piece.append(neighbour)
                }
            }
            let area = piece.reduce(Float(0)) { $0 + (surfels[$1]?.area ?? 0) }
            if area < WallRules.isolatedArea {
                for key in piece {
                    assignment[key] = nil
                }
            }
        }
    }
}
