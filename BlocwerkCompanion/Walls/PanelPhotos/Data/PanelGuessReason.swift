import Foundation

enum PanelGuessReason: Hashable, Sendable {
    /// The next panel that has no new photo.
    case order
    /// Its old photo is clearly the most similar one.
    case looks
    /// Clearly the most similar one, but it already has a new photo. Marked and not preselected.
    case repeated
    /// The reader's earlier answer for this photo.
    case earlier

    var label: String {
        switch self {
        case .order: "Next in order"
        case .looks: "Looks like this one"
        case .repeated: "Looks like this one again"
        case .earlier: "Your earlier answer"
        }
    }
}
