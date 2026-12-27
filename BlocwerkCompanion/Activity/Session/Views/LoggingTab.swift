import SwiftUI

/// The Logging tab: the page of the past session that is open for logging. Its climbs go through the instance's mark
/// queue, as on a boulder's page.
struct LoggingTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(TabBarState.self) private var bar

    var body: some View {
        Group {
            if let session = bar.logging.session, let source = MarkQueues.activeSource(instances: instances, auth: auth) {
                let queue = MarkQueues.queue(for: source, reader: auth.markReader)
                LoggingPage(session: session, service: SessionServices.service(for: instances))
                    .environment(queue)
                    .onChange(of: auth.markReader, initial: true) { MarkQueues.signIn(auth.markReader, to: source) }
            } else {
                BWPage { BWLoadingText() }
            }
        }
        .bwTopBar()
    }
}
