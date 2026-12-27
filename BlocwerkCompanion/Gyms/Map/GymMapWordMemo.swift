import Foundation

/// The words of the last search: while the view moves they go with it instead of jumping about.
@MainActor
final class GymMapWordMemo {
    var floorId: UUID?
    /// The sections' pills were searched; not once they have faded away.
    var isNamed = true
    var words: [GymMapWord] = []
}
