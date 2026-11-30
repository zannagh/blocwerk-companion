/// What a weak part of the wall still needs.
enum HintNeed: Equatable, Hashable, Sendable {
    case notSeen
    case fromTheSide
    case fromBelow
    case closer
    /// Close enough, but every close view was blurred by moving.
    case steadier

    var text: String {
        switch self {
        case .notSeen: "not filmed yet"
        case .fromTheSide: "film it from the side"
        case .fromBelow: "film it from below"
        case .closer: "come closer"
        case .steadier: "move slower here"
        }
    }

    /// The first thing a surfel lacks for green.
    init?(views: SurfelViews, facesDown: Bool, greenMillimetresPerPixel: Float, isConfined: Bool = false) {
        guard let closest = views.bestMillimetresPerPixel else {
            self = .notSeen
            return
        }
        if closest > greenMillimetresPerPixel {
            self = .closer
        } else if !views.hasSharpView {
            self = .steadier
        } else if !isConfined, !views.hasSharpPair {
            self = .fromTheSide
        } else if facesDown, !views.seesUnderside {
            self = .fromBelow
        } else {
            return nil
        }
    }
}
