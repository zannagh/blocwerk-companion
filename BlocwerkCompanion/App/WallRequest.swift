import Foundation

/// A wall the Walls tab is asked to open, from the bottom bar: its overview, or a page of it.
struct WallRequest: Equatable {
    let wallId: UUID
    var page: WallPage?
    /// A boulder of it to open on top.
    var boulderId: UUID?
    /// Tells two requests for the same wall apart, so a second tap opens it again.
    let id = UUID()

    /// The wall, then the boulder.
    var routes: [WallRoute] {
        [route] + (boulderId.map { [.boulder(wallId: wallId, boulderId: $0)] } ?? [])
    }

    var route: WallRoute {
        page.map { .wallPage(wallId: wallId, page: $0) } ?? .wall(wallId)
    }
}
