/// The one piece of advice shown while recording.
enum CaptureHint: Equatable, Hashable, Sendable {
    case stepBack
    case tooDark
    case longExposure
    case pointAtWall
    /// A part of the wall: where it is, what it needs, and which way to turn to it.
    case target(HintPlace, TargetNeed, HintDirection)

    var text: String {
        switch self {
        case .stepBack: "Step back: too close for the depth sensor"
        case .tooDark: "Too dark: add light"
        case .longExposure: "Long exposure: move slowly"
        case .pointAtWall: "Point at the wall"
        case .target(let place, let need, _): "\(place.text): \(need.text)"
        }
    }

    var systemImage: String {
        switch self {
        case .stepBack: "arrow.down.backward"
        case .tooDark: "lightbulb"
        case .longExposure: "camera.aperture"
        case .pointAtWall: "viewfinder"
        case .target(_, _, let direction): direction.systemImage
        }
    }
}
