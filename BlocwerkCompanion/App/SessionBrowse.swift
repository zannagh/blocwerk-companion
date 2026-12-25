import Foundation

/// What a tap on Browse does while a session is live on a wall or in a gym; without one, Browse is as always.
enum SessionBrowse: Equatable {
    /// The Walls tab shows as it was left.
    case stay
    /// The Walls tab shows these pages.
    case open([WallRoute])

    /// - Parameters:
    ///   - isShown: The Walls tab is the one on screen, so this is a second tap.
    ///   - pages: What is on the Walls tab now.
    ///   - last: The boulder last looked at in this place, if it is still there.
    static func step(in place: SessionPlace, isShown: Bool, pages: [WallRoute], last: WallRoute?) -> SessionBrowse {
        if isShown {
            return .open([place.browser])
        }
        // A form or an editor was left for a moment: what is being made there stays.
        if pages.contains(where: \.isWork) {
            return .stay
        }
        guard let last else {
            return .open([place.browser])
        }
        if pages.contains(where: { $0.boulderId == last.boulderId }) {
            return .stay
        }
        return .open([place.browser] + last.way)
    }
}
