import Foundation

enum PanelGuessReason: Hashable, Sendable {
    /// The next panel that has no new photo.
    case order
    /// Its old photo is clearly the most similar one.
    case looks
    /// The reader's earlier answer for this photo.
    case earlier

    var label: String {
        switch self {
        case .order: "Next in order"
        case .looks: "Looks like this one"
        case .earlier: "Your earlier answer"
        }
    }
}
