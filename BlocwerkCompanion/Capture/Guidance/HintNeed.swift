/// What a weak part of the wall still needs.
enum HintNeed: Equatable, Hashable, Sendable {
    case notSeen
    case fromTheSide
    case fromBelow
    case closer

    var text: String {
        switch self {
        case .notSeen: "not filmed yet"
        case .fromTheSide: "film it from the side"
        case .fromBelow: "film it from below"
        case .closer: "come closer"
        }
    }

    /// The first thing a surfel lacks for green.
    init?(views: SurfelViews, facesDown: Bool, greenMillimetresPerPixel: Float, isConfined: Bool = false) {
        guard let sharpest = views.bestMillimetresPerPixel else {
            self = .notSeen
            return
        }
        if sharpest > greenMillimetresPerPixel {
            self = .closer
        } else if !isConfined, !views.hasSharpPair {
            self = .fromTheSide
        } else if facesDown, !views.seesUnderside {
            self = .fromBelow
        } else {
            return nil
        }
    }
}
