import Foundation

/// What the hinted part of the wall needs, with numbers where they help.
enum TargetNeed: Equatable, Hashable, Sendable {
    case notSeen
    /// Metres: how far the camera is now and the most it may be.
    case closer(now: Float, need: Float)
    /// Close enough, but seen too obliquely.
    case straighter
    case steadier
    case fromTheSide
    case fromBelow

    var text: String {
        switch self {
        case .notSeen: "not filmed yet"
        // The app's text is English, so the numbers are too (a point, not the locale's comma).
        case .closer(let now, let need):
            "step closer (now " + String(format: "%.1f", now) + " m, need ≤ " + String(format: "%.1f", need) + " m)"
        case .straighter: "point the phone straight at it"
        case .steadier: "move slower here"
        case .fromTheSide: "one more view from the side"
        case .fromBelow: "film it from below"
        }
    }
}
