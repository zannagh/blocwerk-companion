import simd

/// The sweeps of the mock scan's camera path. The wall's base line is at z = -2.
enum MockSweeps {
    /// Turning this far to the side gives the oblique views.
    private static let turn: Float = 1.0

    /// Standing about 1.5 m back, phone at chest to head height, straight on and turned to both sides.
    static func standing() -> [PathLeg] {
        let rows: [(y: Float, z: Float, lookY: Float)] = [(1.5, -0.45, 1.5), (1.2, -0.5, 0.7), (1.8, -0.5, 2.3)]
        var sweeps: [PathLeg] = []
        for (row, pass) in rows.enumerated() {
            for (index, side) in [Float(0), turn, -turn].enumerated() {
                sweeps.append(sweep(y: pass.y, z: pass.z, lookY: pass.lookY, side: side, reversed: (row + index) % 2 == 1))
            }
        }
        return sweeps
    }

    /// Crouching for the bottom of the wall and holding the phone up for the top.
    static func lowAndHigh() -> [PathLeg] {
        [
            sweep(y: 0.5, z: -0.6, lookY: 0.35, side: 0, reversed: false),
            sweep(y: 0.5, z: -0.6, lookY: 0.35, side: turn, reversed: true),
            sweep(y: 0.5, z: -0.6, lookY: 0.35, side: -turn, reversed: false),
            sweep(y: 2.4, z: -0.4, lookY: 2.8, side: 0, reversed: true),
            sweep(y: 2.4, z: -0.4, lookY: 2.8, side: turn, reversed: false),
            sweep(y: 2.4, z: -0.4, lookY: 2.8, side: -turn, reversed: true),
        ]
    }

    /// The overhang's side walls, filmed from beside them: walking in towards the wall.
    static func sides() -> [PathLeg] {
        let walls: [(x: Float, facing: Float)] = [(0.6, -1), (2, 1)]
        return walls.flatMap { wall -> [PathLeg] in
            let x = wall.x + wall.facing * 1.2
            return [(Float(2.0), Float(2.4)), (2.6, 2.4)].map { height, lookY in
                PathLeg(
                    from: [x, height, -0.6], to: [x, height, -1.9],
                    lookFrom: [wall.x, lookY, -1.0], lookTo: [wall.x, lookY, -1.9], duration: 3)
            }
        }
    }

    /// Under the overhang, looking up into it.
    static func overhang() -> [PathLeg] {
        let passes: [(y: Float, z: Float, aim: SIMD3<Float>)] = [
            (1.9, -0.1, [0, 0.7, -1.2]), (1.4, -0.3, [0, 0.8, -0.9]), (1.2, -1.0, [0.5, 1.0, -0.4]),
            (1.4, -1.25, [-0.5, 1.0, 0.15]), (0.8, -1.45, [0.3, 1.0, -0.25]), (0.7, -0.9, [0, 0.6, -1.0]),
        ]
        return passes.enumerated().map { index, pass in
            .sweep(x: 0.3...2.3, reversed: index % 2 == 1, y: pass.y, z: pass.z, aim: pass.aim, speed: 0.4)
        }
    }

    /// Across the whole wall at one height; turned passes reach past the ends so the edges are
    /// seen from both sides.
    private static func sweep(y: Float, z: Float, lookY: Float, side: Float, reversed: Bool) -> PathLeg {
        .sweep(
            x: (-2.1 - side)...(2.1 - side), reversed: reversed, y: y, z: z,
            aim: [side, lookY - y, -2 - z + 0.1], speed: 0.6)
    }
}
