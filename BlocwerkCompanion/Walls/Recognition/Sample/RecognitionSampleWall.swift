#if DEBUG
import CoreGraphics
import Foundation

/// A made-up wall for screenshots: holds of the usual kinds, always the same for the same number.
struct RecognitionSampleWall: Sendable {
    struct Hold: Sendable {
        let centre: CGPoint
        let radius: Double
        let color: String?
        /// The way of the pull in the photo's pixels, 1 long.
        let pull: CGVector
        let certainty: Double
        /// In the photo's pixels.
        let outline: [CGPoint]
        /// Nobody asks which way a foothold is pulled.
        var isFoothold = false
    }

    struct Kind: Sendable {
        let share: Int
        /// Half width and height, how square, how irregular.
        let across: Double
        let down: Double
        let square: Double
        let wobble: Double
        /// Degrees; 0 pulls down.
        var direction = 0.0
        var isDoubtful = false
    }

    let size: CGSize
    let holds: [Hold]
    /// A photo of its own; else the wall is painted.
    var photo: URL?

    private static let kinds = [
        Kind(share: 5, across: 58, down: 47, square: 2.1, wobble: 0.05, isDoubtful: true),
        Kind(share: 14, across: 47, down: 29, square: 2.5, wobble: 0.07),
        Kind(share: 8, across: 47, down: 23, square: 2.3, wobble: 0.08, direction: 90),
        Kind(share: 5, across: 45, down: 27, square: 2.5, wobble: 0.07, direction: 180),
        Kind(share: 5, across: 22, down: 47, square: 2.4, wobble: 0.05, isDoubtful: true),
        Kind(share: 12, across: 35, down: 22, square: 2.5, wobble: 0.06),
        Kind(share: 7, across: 41, down: 13, square: 3, wobble: 0.06),
        Kind(share: 6, across: 15, down: 12, square: 2.3, wobble: 0.09),
    ]
    private static let colors = [
        "yellow", "red", "blue", "green", "black", "white", "orange", "purple", "pink", "yellow", "black", "blue",
    ]

    init(count: Int) {
        let size = CGSize(width: 1400, height: 1120)
        var random = Seeded(state: 41)
        let all = Self.kinds.flatMap { Array(repeating: $0, count: $0.share) }
        self.size = size
        let scale = min(sqrt(62 / Double(max(count, 1))) * 1.05, 1)
        var holds: [Hold] = []
        for number in 0..<count {
            let kind = all[number * 37 % all.count]
            let grown = scale * random.next(0.86...1.2)
            let turn = (kind.direction + random.next(-19...19)) * .pi / 180
            let radius = max(kind.across, kind.down) * grown
            let centre = Self.place(radius, among: holds, on: size, scale: scale, &random)
            let way = turn + .pi / 2
            holds.append(Hold(
                centre: centre, radius: radius, color: Self.colors[Int(random.next(0...11.99))],
                pull: CGVector(dx: cos(way), dy: sin(way)),
                certainty: number % 31 == 30 ? 1 : kind.isDoubtful && random.next(0...1) < 0.7 ? 4 : 12,
                outline: Self.outline(kind, size: grown, turn: turn, centre: centre, &random),
                isFoothold: kind.across < 20 && kind.down < 20))
        }
        self.holds = holds
    }

    private static func place(
        _ radius: Double, among holds: [Hold], on size: CGSize, scale: Double, _ random: inout Seeded
    ) -> CGPoint {
        var place = CGPoint.zero
        for tries in 0..<300 {
            place = CGPoint(
                x: random.next(radius + 28...size.width - radius - 28), y: random.next(radius + 34...size.height - radius - 100))
            let gap = 27 * scale * (1 - Double(tries) / 300) + 4 * scale
            if holds.allSatisfy({ hypot($0.centre.x - place.x, $0.centre.y - place.y) > ($0.radius + radius) * 0.86 + gap }) {
                break
            }
        }
        return place
    }

    private static func outline(
        _ kind: Kind, size: Double, turn: Double, centre: CGPoint, _ random: inout Seeded
    ) -> [CGPoint] {
        let phases = (random.next(0...6.28), random.next(0...6.28), random.next(0...6.28))
        return (0..<60).map { step in
            let angle = Double(step) / 60 * 2 * .pi
            let wave = sin(2 * angle + phases.0) + 0.8 * sin(3 * angle + phases.1) + 0.5 * sin(5 * angle + phases.2)
            let far = (1 + kind.wobble * wave) * size
            let (c, s) = (cos(angle), sin(angle))
            let x = (c < 0 ? -1 : 1) * pow(abs(c), 2 / kind.square) * kind.across * far
            let y = (s < 0 ? -1 : 1) * pow(abs(s), 2 / kind.square) * kind.down * far
            return CGPoint(x: centre.x + x * cos(turn) - y * sin(turn), y: centre.y + x * sin(turn) + y * cos(turn))
        }
    }

    /// The same numbers with every start.
    struct Seeded {
        var state: UInt64

        mutating func next(_ range: ClosedRange<Double>) -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return range.lowerBound + (range.upperBound - range.lowerBound) * Double(state >> 33) / Double(1 << 31)
        }
    }
}
#endif
