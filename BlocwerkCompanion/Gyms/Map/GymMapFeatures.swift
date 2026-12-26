import CoreGraphics

/// The measures of stairs and wall lines, as the website's `gym-map-layers.js`.
enum GymMapFeatures {
    /// From one tread to the next, in units of the floor.
    private static let tread = 0.6
    /// The least of it on the screen, so that treads stay lines.
    private static let leastTread = 4.0
    private static let mostSteps = 60.0

    /// From the left at the top on: top right, bottom right, bottom left.
    static func corners(of stairs: GymMapStairs) -> [CGPoint] {
        let angle = stairs.turn * .pi / 180
        let (cosine, sine) = (cos(angle), sin(angle))
        let signs: [(Double, Double)] = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        return signs.map { sign in
            let (x, y) = (sign.0 * stairs.width / 2, sign.1 * stairs.height / 2)
            return CGPoint(x: stairs.x + x * cosine - y * sine, y: stairs.y + x * sine + y * cosine)
        }
    }

    static func steps(height: Double, scale: CGFloat) -> Int {
        let fitting = (height * Double(scale) / leastTread).rounded(.down)
        return Int(max(2, min(mostSteps, (height / tread).rounded(), fitting)))
    }

    /// On the screen.
    static func width(of thickness: GymMapThickness, scale: CGFloat) -> CGFloat {
        switch thickness {
        case .thin: max(2, scale * 0.17)
        case .normal: max(3.5, scale * 0.34)
        case .thick: max(5.5, scale * 0.56)
        }
    }
}
