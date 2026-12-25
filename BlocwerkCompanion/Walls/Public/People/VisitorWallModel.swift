import Foundation
import Observation

/// What a visitor sees of a wall's people, read once for its Activity and Members pages together: the made-up names
/// belong to one answer, so two reads would give one person two names. Held in memory only.
@MainActor
@Observable
final class VisitorWallModel {
    private(set) var state = State.loading
    @ObservationIgnored private var reading: Task<Void, Never>?

    enum State: Equatable {
        case loading
        case shown(VisitorWall)
        /// No answer: an older instance, a wall that is not public any more, or no connection.
        case unavailable
    }

    /// Reads the wall unless it was read; without an answer the next page to appear asks again.
    func load(from visitor: PublicVisitorAPI) async {
        if case .shown = state {
            return
        }
        await read(from: visitor)
    }

    /// Reads it anew. The read is no page's own: a page swiped away would end it for the other one too.
    func read(from visitor: PublicVisitorAPI) async {
        if reading == nil {
            reading = Task {
                state = await visitor.wall().map(State.shown) ?? .unavailable
                reading = nil
            }
        }
        await reading?.value
    }
}
