import SwiftUI

/// The Session tab: the live session's page. Logging goes through the instance's mark queue, as on a boulder's page.
struct SessionTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(TabBarState.self) private var bar

    var body: some View {
        Group {
            if let session = bar.session, let source {
                let queue = MarkQueues.queue(for: source)
                SessionPage(session: session, service: SessionServices.service(for: instances))
                    .environment(queue)
                    .onChange(of: reader, initial: true) { queue.reader = reader }
            } else {
                BWPage { BWLoadingText() }
            }
        }
        .bwTopBar()
    }

    private var reader: UUID? {
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    private var source: (any WallDataSource)? {
        if DebugLaunch.tabSamples != nil {
            return FixtureWallDataSource()
        }
        guard auth.state.isSignedIn, let client = instances.client else {
            return nil
        }
        return HTTPWallDataSource(client: client)
    }
}
