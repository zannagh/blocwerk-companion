import Foundation

/// Cutting plans for climbing-wall volumes (pyramids, diamonds and hip roofs): the flat pieces with per-edge lengths
/// and bevel angles, and the assembly the preview draws. A port of the web's `VolumeCalculator`.
enum VolumeCalculator {
    static func pyramid(sides n: Int, baseEdge a: Double, height h: Double, thickness t: Double) throws -> VolumeResult {
        guard (3...8).contains(n) else {
            throw CalculatorError("Side count must be between 3 and 8.")
        }
        guard a > 0, h > 0, t > 0 else {
            throw CalculatorError("All dimensions must be positive.")
        }
        let count = Double(n)
        let apothem = a / (2 * tan(Double.pi / count))
        let slant = (h * h + apothem * apothem).squareRoot()
        let bevel = atan2(h, apothem)
        let dihedral = GeometryMath.degrees(2 * atan(tan(bevel) * cos(Double.pi / count)))
        let miter = (180 - dihedral) / 2
        let effectiveBase = max(0, a - 2 * t / tan(bevel))
        let effectiveSlant = max(0, slant - t / sin(bevel))
        let baseBevel = GeometryMath.degrees(bevel)
        var pieces = (1...n).map { index in
            Self.face(name: "Face \(index)", base: effectiveBase, slant: effectiveSlant, baseBevel: baseBevel, miter: miter)
        }
        pieces.append(CutPiece(
            name: "Base", vertices: basePolygon2D(n, edge: effectiveBase),
            bevels: Array(repeating: 90 - baseBevel, count: n), lengths: Array(repeating: effectiveBase, count: n)))
        return VolumeResult(
            pieces: pieces, dihedralAngle: dihedral, baseBevelAngle: baseBevel, miterAngle: miter, slantHeight: slant,
            apothem: apothem, baseVertices: basePolygon3D(n, edge: a), apex: CutPoint3(x: 0, y: h, z: 0))
    }

    static func pyramid(sides n: Int, faceAngle: Double, edgeLength: Double, thickness t: Double) throws -> VolumeResult {
        guard (3...8).contains(n) else {
            throw CalculatorError("Side count must be between 3 and 8.")
        }
        guard faceAngle > 0, faceAngle < 90, edgeLength > 0, t > 0 else {
            throw CalculatorError("Invalid dimensions.")
        }
        let angle = GeometryMath.radians(faceAngle)
        let height = edgeLength * sin(angle)
        let halfBase = edgeLength * cos(angle)
        return try pyramid(sides: n, baseEdge: 2 * halfBase * tan(Double.pi / Double(n)), height: height, thickness: t)
    }

    /// An isosceles triangle with its base on the x axis, the way a pyramid face or hip end is cut.
    static func face(name: String, base: Double, slant: Double, baseBevel: Double, miter: Double) -> CutPiece {
        let side = (base / 2 * (base / 2) + slant * slant).squareRoot()
        return CutPiece(
            name: name,
            vertices: [CutPoint2(x: -base / 2, y: 0), CutPoint2(x: base / 2, y: 0), CutPoint2(x: 0, y: slant)],
            bevels: [90 - baseBevel, miter, miter], lengths: [base, side, side])
    }

    /// The isometric projection the assembled preview uses.
    static func project(_ p: CutPoint3) -> CutPoint2 {
        let cos30 = cos(Double.pi / 6)
        let sin30 = sin(Double.pi / 6)
        return CutPoint2(x: (p.x - p.z) * cos30, y: -(p.y - (p.x + p.z) * sin30))
    }

    private static func basePolygon3D(_ n: Int, edge: Double) -> [CutPoint3] {
        let radius = edge / (2 * sin(Double.pi / Double(n)))
        return (0..<n).map { index in
            let angle = 2 * Double.pi * Double(index) / Double(n) - Double.pi / 2
            return CutPoint3(x: radius * cos(angle), y: 0, z: radius * sin(angle))
        }
    }

    private static func basePolygon2D(_ n: Int, edge: Double) -> [CutPoint2] {
        let radius = edge / (2 * sin(Double.pi / Double(n)))
        return (0..<n).map { index in
            let angle = 2 * Double.pi * Double(index) / Double(n) - Double.pi / 2
            return CutPoint2(x: radius * cos(angle), y: radius * sin(angle))
        }
    }
}
