import Foundation

/// What the Walls tab reads, polls and offers, decided apart from the view so the tests pin each rule.
enum WallsTabRules {
    /// The fixtures in debug screenshots; else the active instance, once this iPhone is signed in there; else the
    /// demo wall of the instance in use (or of any, before one is set), read with its share token and no account.
    static func source(
        fixtures: (any WallDataSource)?, isSignedIn: Bool, client: APIClient?, active: URL?, demoInstance: URL?,
        demo: (any WallDataSource)?
    ) -> (any WallDataSource)? {
        if let fixtures {
            return fixtures
        }
        if isSignedIn, let client {
            return HTTPWallDataSource(client: client)
        }
        // Another instance's demo waits until it is asked there.
        return active == nil || demoInstance == active ? demo : nil
    }

    /// The feed whose reader's own rows are polled in the foreground; none for a read-only reader, who has no rows.
    static func feedToPoll(_ source: any WallDataSource, isActive: Bool) -> (any WallFeedSource)? {
        guard isActive, !source.isReadOnly else {
            return nil
        }
        return source as? any WallFeedSource
    }

    /// Whether an opened invite link is offered: joining needs an account, so for a read-only reader it waits,
    /// pending, until the sign-in.
    static func offersInvites(_ source: any WallDataSource) -> Bool {
        !source.isReadOnly
    }

    /// Whether the Walls tab asks the active instance for its demo: once this iPhone's key there was read, and no
    /// account is signed in. Signed in, the wall list asks (`demoSwitch`).
    static func loadsDemo(isSignedIn: Bool, keyRead: Bool) -> Bool {
        keyRead && !isSignedIn
    }

    /// What the list does with the demo once the reader's own walls are read: offered below an empty list, gone (with
    /// its files) with the first wall of their own. Nothing while the demo itself is the list, or the list is not read.
    static func demoSwitch(isReadOnly: Bool, list: WallListState) -> DemoSwitch {
        guard !isReadOnly, case .loaded(let walls) = list else {
            return .keep
        }
        return walls.walls.isEmpty ? .offer : .forget
    }

    /// The source a pushed page reads: the demo's own for the demo wall offered below an empty list, the public one
    /// for a wall the reader only visits, else the tab's. `nil` for a page of that wall a visitor does not get.
    static func routeSource(
        _ route: WallRoute, base: any WallDataSource, demo: (any WallDataSource)?, demoWallId: UUID?,
        visited: (any WallDataSource)? = nil, visitedWallId: UUID? = nil
    ) -> (any WallDataSource)? {
        if let visitedWallId, route.namedWallId == visitedWallId {
            return PublicWallBrowser.allows(route, on: visitedWallId) ? visited : nil
        }
        guard let demo, let demoWallId, !base.isReadOnly, route.wallId == demoWallId else {
            return base
        }
        return demo
    }

    /// The pages without those a mere visitor of the wall does not get, so that the wall itself shows instead.
    static func reachable(_ routes: [WallRoute], visitedWalls: Set<UUID>) -> [WallRoute] {
        routes.filter { route in
            guard let wallId = route.namedWallId, visitedWalls.contains(wallId) else {
                return true
            }
            return PublicWallBrowser.allows(route, on: wallId)
        }
    }

    /// What the Walls tab shows signed out while the demo is not there to read.
    static func signedOutScreen(_ state: DemoWallState) -> SignedOutWalls {
        switch state {
        case .idle, .loading, .ready: .loading
        case .failed(let message): .failed(message)
        case .missing: .signIn
        }
    }

    enum DemoSwitch: Equatable {
        case keep
        case offer
        case forget
    }

    enum SignedOutWalls: Equatable {
        case loading
        /// The instance could not be asked and no demo was saved: Retry, or sign in.
        case failed(String)
        /// The instance has no demo: the sign-in card, as before.
        case signIn
    }
}
