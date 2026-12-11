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
}
