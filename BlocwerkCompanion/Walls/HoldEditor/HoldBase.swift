import Foundation

/// What a hold is screwed onto.
enum HoldBase: Equatable, Sendable {
    /// A new hold nobody has said it of: the instance decides when it is saved.
    case undecided
    case wall
    /// Another hold of the photo; a new one by the id it has here.
    case on(UUID)

    init(read id: UUID?) {
        self = id.map(HoldBase.on) ?? .wall
    }

    var holdId: UUID? {
        if case .on(let id) = self {
            return id
        }
        return nil
    }

    /// The same base once the holds added here have their saved ids.
    func renamed(_ progress: PanelHoldProgress) -> HoldBase {
        holdId.flatMap(progress.savedId).map(HoldBase.on) ?? self
    }
}
