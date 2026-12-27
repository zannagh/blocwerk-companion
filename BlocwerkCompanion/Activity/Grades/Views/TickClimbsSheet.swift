import SwiftUI

/// The past session's sheet of "Tick climbs": it opens on its Where step with the activity's start and length, and what is
/// ticked there joins this activity. The Logging tab then shows the session. It hangs on the page, not on the button: the
/// button goes once the session is open, and the sheet's dismissal still has to run `finish`.
struct TickClimbsSheet: ViewModifier {
    let detail: ActivityDetail
    let reload: () async -> Void
    @Binding var presented: Bool

    /// The sheet was closed by its buttons; nil when it was swiped away.
    @State private var closed: PastSessionModel?
    @Environment(\.activityService) private var service
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(TabBarState.self) private var bar: TabBarState?

    func body(content: Content) -> some View {
        content.sheet(isPresented: $presented, onDismiss: finish) { sheet }
    }

    @ViewBuilder
    private var sheet: some View {
        if let service {
            let source = MarkQueues.activeSource(instances: instances, auth: auth)
            let queue = source.map { MarkQueues.queue(for: $0, reader: auth.markReader) }
            PastSessionSheet(
                service: service, queue: queue, gyms: GymServices.service(for: instances),
                timeZone: bar?.dayZone ?? .current, times: (detail.startedAt, detail.tickClimbsMinutes),
                opened: { bar?.logging.opened($0) }
            ) { model in
                closed = model
                presented = false
            }
            .onChange(of: auth.markReader, initial: true) {
                if let source {
                    MarkQueues.signIn(auth.markReader, to: source)
                }
            }
        }
    }

    /// Whatever the sheet did to the activity, the page reads it again; a session added by grade is told to Health.
    private func finish() {
        closed?.ended?.post()
        closed = nil
        Task { await reload() }
    }
}
