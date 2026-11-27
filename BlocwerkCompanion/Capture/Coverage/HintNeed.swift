/// What a weak part of the wall still needs.
enum HintNeed: Equatable, Hashable, Sendable {
    case notSeen
    case straightOn
    case fromTheSide
    case fromBelow
    case closer

    var text: String {
        switch self {
        case .notSeen: "not filmed yet"
        case .straightOn: "film it straight on"
        case .fromTheSide: "film it from the side"
        case .fromBelow: "film it from below"
        case .closer: "come closer"
        }
    }

    /// The first thing a surfel lacks for green.
    init?(views: SurfelViews, facesDown: Bool, greenMillimetresPerPixel: Float) {
        guard let sharpest = views.bestMillimetresPerPixel else {
            self = .notSeen
            return
        }
        if !views.bins.contains(.frontal) {
            self = .straightOn
        } else if views.bins.obliqueCount < CoverageRules.greenObliqueBins {
            self = .fromTheSide
        } else if facesDown, !views.bins.contains(.lookingUp) {
            self = .fromBelow
        } else if sharpest > greenMillimetresPerPixel {
            self = .closer
        } else {
            return nil
        }
    }
}
