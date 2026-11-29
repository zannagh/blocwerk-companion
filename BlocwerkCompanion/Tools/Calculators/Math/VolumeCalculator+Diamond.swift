import Foundation

extension VolumeCalculator {
    static func diamond(width w: Double, length l: Double, tipHeight h: Double, thickness t: Double) throws -> VolumeResult {
        guard w > 0, l > 0, h > 0, t > 0 else {
            throw CalculatorError("All dimensions must be positive.")
        }
        let halfW = w / 2
        let halfL = l / 2
        let slantW = (h * h + halfL * halfL).squareRoot()
        let slantL = (h * h + halfW * halfW).squareRoot()
        let bevelW = GeometryMath.degrees(atan2(h, halfL))
        let bevelL = GeometryMath.degrees(atan2(h, halfW))
        let miter = (180 - dihedral(halfW: halfW, halfL: halfL, height: h)) / 2
        let effW = max(0, w - 2 * t / tan(GeometryMath.radians(bevelL)))
        let effL = max(0, l - 2 * t / tan(GeometryMath.radians(bevelW)))
        let effSlantW = max(0, slantW - t / sin(GeometryMath.radians(bevelW)))
        let effSlantL = max(0, slantL - t / sin(GeometryMath.radians(bevelL)))
        let widthFace = face(name: "", base: effW, slant: effSlantW, baseBevel: bevelW, miter: miter)
        let lengthFace = face(name: "", base: effL, slant: effSlantL, baseBevel: bevelL, miter: miter)
        return VolumeResult(
            pieces: ["top", "bottom"].flatMap { half in
                [("Width Face 1", widthFace), ("Width Face 2", widthFace), ("Length Face 1", lengthFace), ("Length Face 2", lengthFace)]
                    .map { name, piece in
                        var named = piece
                        named.name = "\(name) (\(half))"
                        return named
                    }
            },
            dihedralAngle: dihedral(halfW: halfW, halfL: halfL, height: h), baseBevelAngle: (bevelW + bevelL) / 2,
            miterAngle: miter, slantHeight: (slantW + slantL) / 2, apothem: 0,
            baseVertices: [
                CutPoint3(x: halfW, y: 0, z: 0), CutPoint3(x: 0, y: 0, z: halfL),
                CutPoint3(x: -halfW, y: 0, z: 0), CutPoint3(x: 0, y: 0, z: -halfL),
            ],
            apex: CutPoint3(x: 0, y: h, z: 0), bottomApex: CutPoint3(x: 0, y: -h, z: 0))
    }

    /// The angle between a width face and a length face, from their normals.
    private static func dihedral(halfW: Double, halfL: Double, height h: Double) -> Double {
        let left = CutPoint3(x: -halfW, y: 0, z: 0)
        let right = CutPoint3(x: halfW, y: 0, z: 0)
        let tip = CutPoint3(x: 0, y: h, z: 0)
        let widthNormal = (right - left).cross(tip - left)
        let lengthNormal = (CutPoint3(x: 0, y: 0, z: halfL) - right).cross(tip - right)
        return GeometryMath.degrees(acos(abs(widthNormal.normalized.dot(lengthNormal.normalized))))
    }
}
