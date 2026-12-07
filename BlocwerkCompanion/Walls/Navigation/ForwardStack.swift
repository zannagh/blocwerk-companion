/// The pages gone back from, for the right-edge swipe forward (the browser's forward). Going back keeps the pages
/// left; going forward to the next of them takes it off; going anywhere else clears them.
struct ForwardStack<Route: Hashable> {
    /// The pages to go forward to, the next one last.
    private(set) var routes: [Route] = []

    var next: Route? { routes.last }

    /// Updates the stack for a change of the navigation path from `old` to `new`.
    mutating func pathChanged(from old: [Route], to new: [Route]) {
        if new.count < old.count, Array(old.prefix(new.count)) == new {
            routes.append(contentsOf: old.dropFirst(new.count).reversed())
        } else if new.count == old.count + 1, Array(new.prefix(old.count)) == old, new.last == routes.last {
            routes.removeLast()
        } else if new != old {
            routes = []
        }
    }
}
