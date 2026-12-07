/// A tab's navigation path (Walls, Activity) with its forward stack. The stack's own moves (swipe back, a link, the swipe
/// forward) go through `move(to:)` and keep the pages gone back from; a jump the app makes itself (instance switch,
/// sign-out, tab reset, opening a wall, back to My Walls) goes through `reset(to:)` and forgets them, so a swipe
/// forward never leads into another instance's or account's pages.
struct WallsPath<Route: Hashable> {
    private(set) var routes: [Route]
    private(set) var forward = ForwardStack<Route>()

    init(_ routes: [Route] = []) {
        self.routes = routes
    }

    mutating func move(to new: [Route]) {
        forward.pathChanged(from: routes, to: new)
        routes = new
    }

    mutating func reset(to new: [Route] = []) {
        forward = ForwardStack()
        routes = new
    }
}
