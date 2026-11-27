/// Short advice shown while recording.
enum CaptureHint: Equatable, Hashable, Sendable {
    case stepBack
    case moveCloser
    case slower
    case tooDark
    case longExposure
    case aimUpIntoOverhang
    case pointAtWall

    var text: String {
        switch self {
        case .stepBack: "Step back"
        case .moveCloser: "Move closer"
        case .slower: "Slower"
        case .tooDark: "Too dark: add light"
        case .longExposure: "Long exposure: move slowly"
        case .aimUpIntoOverhang: "Aim up into the overhang"
        case .pointAtWall: "Point at the wall"
        }
    }

    var systemImage: String {
        switch self {
        case .stepBack: "arrow.down.backward"
        case .moveCloser: "arrow.up.forward"
        case .slower: "tortoise"
        case .tooDark: "lightbulb"
        case .longExposure: "camera.aperture"
        case .aimUpIntoOverhang: "arrow.up.to.line"
        case .pointAtWall: "viewfinder"
        }
    }
}
