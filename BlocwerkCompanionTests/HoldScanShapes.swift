import Foundation
import simd
@testable import Blocwerk

/// Made-up holds on a flat wall, in metres.
enum HoldScanShapes {
    static let width: Float = 0.2

    static func dome(_ x: Float, _ y: Float, at middle: SIMD2<Float>, radius: Float) -> Float {
        max(0, radius * radius - simd_length_squared(SIMD2(x, y) - middle)).squareRoot()
    }

    /// A piece of wall as large as the box, as heights in a grid.
    static func wall(steps: Int = 100, _ height: (Float, Float) -> Float) -> HoldMesh {
        var mesh = HoldMesh()
        for row in 0...steps {
            for column in 0...steps {
                let x = width * (Float(column) / Float(steps) - 0.5)
                let y = width * (Float(row) / Float(steps) - 0.5)
                mesh.positions.append([x, y, height(x, y)])
                mesh.normals.append([0, 0, 1])
                mesh.textureCoordinates.append([x, y])
            }
        }
        for row in 0..<steps {
            for column in 0..<steps {
                let corner = UInt32(row * (steps + 1) + column)
                let above = corner + UInt32(steps + 1)
                mesh.indices += [corner, corner + 1, above, corner + 1, above + 1, above]
            }
        }
        return mesh
    }

    /// A knob on a shallow base, and a low ledge from it to the side of the box.
    static func knobBesideALedge() -> HoldMesh {
        wall { x, y in
            let distance = simd_length(SIMD2(x, y))
            let base = max(0, 0.2 * (0.075 - distance))
            let ledge: Float = abs(y) < 0.01 && x > 0 ? 0.0065 : 0
            return max(base, dome(x, y, at: [0, 0], radius: 0.035), ledge)
        }
    }

    /// One hold with two domes, the smaller one past the side of the box.
    static func twoLobes() -> HoldMesh {
        wall { x, y in
            max(dome(x, y, at: [0, 0], radius: 0.045), dome(x, y, at: [0.073, 0], radius: 0.035))
        }
    }

    static func twoDomes(steps: Int = 100) -> HoldMesh {
        wall(steps: steps) { x, y in
            max(dome(x, y, at: [0, 0], radius: 0.05), dome(x, y, at: [0.088, 0], radius: 0.05))
        }
    }

    /// A long hold without a crease, larger than the box.
    static func longHold(steps: Int = 100) -> HoldMesh {
        wall(steps: steps) { x, y in max(0, 0.03 * 0.03 - y * y).squareRoot() * (1 + 0.2 * cos(x * 30)) }
    }
}
