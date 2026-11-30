/// The one piece of advice shown while recording.
enum CaptureHint: Equatable, Hashable, Sendable {
    case stepBack
    case tooDark
    case longExposure
    case pointAtWall
    /// A part of the wall: where it is, what it needs, and which way to turn to it.
    case target(HintPlace, TargetNeed, HintDirection)
    /// What the current stage asks for when no part of the wall is the point.
    case stage(StageHint)
    /// Nothing new for a while: one move towards the nearest weak surface.
    case stall(StallAdvice)

    var text: String {
        switch self {
        case .stepBack: "Step back to about 1 m: closer adds little detail"
        case .tooDark: "Too dark: add light"
        case .longExposure: "Long exposure: move slowly"
        case .pointAtWall: "Point at the wall"
        case .target(let place, let need, _): "\(place.text): \(need.text)"
        case .stage(let hint): hint.text
        case .stall(let advice): advice.text
        }
    }

    var systemImage: String {
        switch self {
        case .stepBack: "arrow.down.backward"
        case .tooDark: "lightbulb"
        case .longExposure: "camera.aperture"
        case .pointAtWall: "viewfinder"
        case .target(_, _, let direction): direction.systemImage
        case .stage(let hint): hint.systemImage
        case .stall(let advice): advice.systemImage
        }
    }
}
