import Foundation

extension VolumeCalculator {
    /// A hip roof: a rectangular base rising to a horizontal ridge, all four sides sloping in.
    static func roof(
        baseLength l: Double, baseWidth b: Double, ridgeLength r: Double, height h: Double, thickness t: Double
    ) throws -> VolumeResult {
        guard l > 0, b > 0, h > 0, t > 0 else {
            throw CalculatorError("All dimensions must be positive.")
        }
        guard r > 0, r <= l else {
            throw CalculatorError("Ridge length must be greater than 0 and no longer than the base length.")
        }
        let halfB = b / 2
        let hipRun = (l - r) / 2
        let longAngle = atan2(h, halfB)
        let hipAngle = atan2(h, hipRun)
        let slantLong = (h * h + halfB * halfB).squareRoot()
        let slantHip = (h * h + hipRun * hipRun).squareRoot()
        let corners = [
            CutPoint3(x: l / 2, y: 0, z: halfB), CutPoint3(x: -l / 2, y: 0, z: halfB),
            CutPoint3(x: -l / 2, y: 0, z: -halfB), CutPoint3(x: l / 2, y: 0, z: -halfB),
        ]
        let ridge = [CutPoint3(x: -r / 2, y: h, z: 0), CutPoint3(x: r / 2, y: h, z: 0)]
        let front = [corners[1], corners[0], ridge[1], ridge[0]]
        let ridgeDihedral = dihedral(front, [corners[3], corners[2], ridge[0], ridge[1]], ridge[0], ridge[1])
        let hipDihedral = dihedral(front, [corners[0], corners[3], ridge[1]], corners[0], ridge[1])
        let hipMiter = 90 - hipDihedral / 2
        let ridgeMiter = 90 - ridgeDihedral / 2
        let longDeg = GeometryMath.degrees(longAngle)
        let hipDeg = GeometryMath.degrees(hipAngle)
        let effL = max(0, l - 2 * t / tan(longAngle))
        let effB = max(0, b - 2 * t / tan(hipAngle))
        let effLong = max(0, slantLong - t / sin(longAngle))
        let effHip = max(0, slantHip - t / sin(hipAngle))
        let longFace = roofLongFace(bottom: effL, top: r, slant: effLong, baseBevel: longDeg, hipMiter: hipMiter, ridgeMiter: ridgeMiter)
        let hipEnd = face(name: "Hip end", base: effB, slant: effHip, baseBevel: hipDeg, miter: hipMiter)
        return VolumeResult(
            pieces: [longFace, longFace, hipEnd, hipEnd, roofBase(length: effL, width: effB, longAngle: longDeg, hipAngle: hipDeg)],
            dihedralAngle: ridgeDihedral, baseBevelAngle: 90 - longDeg, miterAngle: hipMiter, slantHeight: slantLong,
            apothem: halfB, baseVertices: corners, apex: CutPoint3(x: 0, y: h, z: 0), bottomApex: nil, ridgeVertices: ridge)
    }

    private static func roofLongFace(
        bottom: Double, top: Double, slant: Double, baseBevel: Double, hipMiter: Double, ridgeMiter: Double
    ) -> CutPiece {
        let vertices = [
            CutPoint2(x: -bottom / 2, y: 0), CutPoint2(x: bottom / 2, y: 0),
            CutPoint2(x: top / 2, y: slant), CutPoint2(x: -top / 2, y: slant),
        ]
        let side = GeometryMath.distance(vertices[1], vertices[2])
        return CutPiece(
            name: "Long face", vertices: vertices, bevels: [90 - baseBevel, hipMiter, ridgeMiter, hipMiter],
            lengths: [bottom, side, top, side])
    }

    private static func roofBase(length: Double, width: Double, longAngle: Double, hipAngle: Double) -> CutPiece {
        CutPiece(
            name: "Base",
            vertices: [
                CutPoint2(x: -length / 2, y: -width / 2), CutPoint2(x: length / 2, y: -width / 2),
                CutPoint2(x: length / 2, y: width / 2), CutPoint2(x: -length / 2, y: width / 2),
            ],
            bevels: [90 - longAngle, 90 - hipAngle, 90 - longAngle, 90 - hipAngle], lengths: [length, width, length, width])
    }

    /// The angle between two faces along their shared edge, measured from their centroids.
    private static func dihedral(
        _ faceA: [CutPoint3], _ faceB: [CutPoint3], _ edge0: CutPoint3, _ edge1: CutPoint3
    ) -> Double {
        let axis = (edge1 - edge0).normalized
        let mid = CutPoint3(x: (edge0.x + edge1.x) / 2, y: (edge0.y + edge1.y) / 2, z: (edge0.z + edge1.z) / 2)
        let a = perpendicular(CutPoint3.centroid(faceA) - mid, to: axis)
        let b = perpendicular(CutPoint3.centroid(faceB) - mid, to: axis)
        let sizes = a.length * b.length
        guard sizes > 0 else {
            return 0
        }
        return GeometryMath.degrees(acos(min(max(a.dot(b) / sizes, -1), 1)))
    }

    private static func perpendicular(_ v: CutPoint3, to axis: CutPoint3) -> CutPoint3 {
        let along = v.dot(axis)
        return CutPoint3(x: v.x - along * axis.x, y: v.y - along * axis.y, z: v.z - along * axis.z)
    }
}
