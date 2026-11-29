import Foundation

/// An angle change wedge: a triangular prism that sits on a wall at `wall` and presents a face at `target`. All angles
/// are absolute from horizontal (0° horizontal, 90° vertical). The face and the lower portion must sit on opposite
/// sides of the wall angle, or the lower portion never returns to the wall. A port of the web's `WedgeCalculator`.
enum WedgeCalculator {
    static func calculate(
        wall: Double, target: Double, faceWidth: Double, faceHeight: Double, thickness: Double, lower: Double? = nil
    ) throws -> WedgeResult {
        try validate(wall: wall, target: target, faceWidth: faceWidth, faceHeight: faceHeight, thickness: thickness, lower: lower)
        let lowerAngle = lower ?? 0
        let phiFace = GeometryMath.radians(target - wall)
        let phiLower = GeometryMath.radians(lowerAngle - wall)
        // The wall is the x axis, +y points into the room, the tip sits `depth` from the wall.
        let depth = faceHeight * abs(sin(phiFace))
        let sign: Double = sin(phiFace) >= 0 ? 1 : -1
        let a = CutPoint2(x: 0, y: 0)
        let b = CutPoint2(x: sign * faceHeight * cos(phiFace), y: depth)
        let c = CutPoint2(x: b.x - depth / tan(phiLower), y: 0)
        let lowerLength = depth / abs(sin(phiLower))
        let faceToWall = abs(target - wall)
        let faceToLower = abs(target - lowerAngle)
        let lowerToWall = abs(lowerAngle - wall)
        let cross = [a, b, c]
        let hasLower = lower != nil
        return WedgeResult(
            pieces: [
                panel("Face", length: faceHeight, width: faceWidth, bottomFold: faceToWall, topFold: faceToLower),
                panel(
                    hasLower ? "Lower portion" : "Base (return)", length: lowerLength, width: faceWidth,
                    bottomFold: lowerToWall, topFold: faceToLower),
                endPanel("Side (end)", cross),
            ],
            crossSection: cross, crossSectionLabels: ["Face", hasLower ? "Lower" : "Base", "Wall"],
            crossSectionEdgeLengths: [
                GeometryMath.distance(a, b), GeometryMath.distance(b, c), GeometryMath.distance(c, a),
            ],
            crossSectionEdgeAngles: [faceToWall, faceToLower, lowerToWall], angleChange: target - wall,
            lowerPortionAngle: lower, lowerPortionLength: lowerLength, faceToLowerFold: hasLower ? faceToLower : nil,
            lowerToWallFold: hasLower ? lowerToWall : nil, depth: depth, wallFootprint: abs(c.x - a.x),
            overallWidth: faceWidth + 2 * thickness)
    }

    private static func validate(
        wall: Double, target: Double, faceWidth: Double, faceHeight: Double, thickness: Double, lower: Double?
    ) throws {
        guard faceWidth > 0, faceHeight > 0, thickness > 0 else {
            throw CalculatorError("Face size and thickness must be positive.")
        }
        guard wall > 0, wall < 180 else {
            throw CalculatorError("Wall angle must be between 0° and 180°.")
        }
        guard target > 0, target < 180 else {
            throw CalculatorError("Resulting face angle must be between 0° and 180°.")
        }
        guard abs(target - wall) >= 1e-6 else {
            throw CalculatorError("Resulting face angle must differ from the wall angle.")
        }
        let lowerAngle = lower ?? 0
        guard lowerAngle >= 0, lowerAngle < 180 else {
            throw CalculatorError("Lower portion angle must be between 0° and 180°.")
        }
        guard abs(lowerAngle - wall) >= 1e-6 else {
            throw CalculatorError("Lower portion angle must differ from the wall angle so it can fold back to it.")
        }
        // The face and the lower portion straddle the wall: one steeper, one shallower.
        guard (target - wall).sign != (lowerAngle - wall).sign else {
            throw CalculatorError(
                "The resulting face and the lower portion must be on opposite sides of the wall angle "
                    + "(one steeper, one shallower); otherwise the lower portion never returns to the wall.")
        }
    }

    /// A board laid flat: x is its width, y its length; the two cross-cut ends carry the fold bevels.
    private static func panel(_ name: String, length: Double, width: Double, bottomFold: Double, topFold: Double) -> CutPiece {
        CutPiece(
            name: name,
            vertices: [
                CutPoint2(x: 0, y: 0), CutPoint2(x: width, y: 0), CutPoint2(x: width, y: length), CutPoint2(x: 0, y: length),
            ],
            bevels: [bottomFold, 90, topFold, 90], lengths: [width, length, width, length])
    }

    private static func endPanel(_ name: String, _ cross: [CutPoint2]) -> CutPiece {
        let count = cross.count
        let lengths = (0..<count).map { GeometryMath.distance(cross[$0], cross[($0 + 1) % count]) }
        let angles = (0..<count).map { index in
            interiorAngle(cross[(index - 1 + count) % count], cross[index], cross[(index + 1) % count])
        }
        return CutPiece(name: name, quantity: 2, vertices: cross, bevels: angles, lengths: lengths)
    }

    private static func interiorAngle(_ prev: CutPoint2, _ curr: CutPoint2, _ next: CutPoint2) -> Double {
        let v1 = (x: prev.x - curr.x, y: prev.y - curr.y)
        let v2 = (x: next.x - curr.x, y: next.y - curr.y)
        let l1 = (v1.x * v1.x + v1.y * v1.y).squareRoot()
        let l2 = (v2.x * v2.x + v2.y * v2.y).squareRoot()
        guard l1 > 0, l2 > 0 else {
            return 0
        }
        return GeometryMath.degrees(acos(min(max((v1.x * v2.x + v1.y * v2.y) / (l1 * l2), -1), 1)))
    }
}
