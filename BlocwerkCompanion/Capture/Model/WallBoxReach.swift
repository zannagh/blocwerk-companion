/// How far the wall box reaches out from the base line towards the climber, and behind it.
struct WallBoxReach: Codable, Equatable, Sendable {
    var frontMeters: Float
    var backMeters: Float

    init(_ box: WallBox) {
        frontMeters = box.front
        backMeters = box.back
    }
}
