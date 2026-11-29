import Foundation

/// A point of the assembled volume, in millimetres: x across, y up, z deep.
struct CutPoint3: Equatable {
    var x: Double
    var y: Double
    var z: Double

    static func - (a: CutPoint3, b: CutPoint3) -> CutPoint3 {
        CutPoint3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z)
    }

    func dot(_ other: CutPoint3) -> Double {
        x * other.x + y * other.y + z * other.z
    }

    func cross(_ other: CutPoint3) -> CutPoint3 {
        CutPoint3(x: y * other.z - z * other.y, y: z * other.x - x * other.z, z: x * other.y - y * other.x)
    }

    var length: Double {
        dot(self).squareRoot()
    }

    var normalized: CutPoint3 {
        let size = length
        return size > 0 ? CutPoint3(x: x / size, y: y / size, z: z / size) : self
    }

    static func centroid(_ points: [CutPoint3]) -> CutPoint3 {
        let count = Double(points.count)
        return CutPoint3(
            x: points.reduce(0) { $0 + $1.x } / count,
            y: points.reduce(0) { $0 + $1.y } / count,
            z: points.reduce(0) { $0 + $1.z } / count)
    }
}
