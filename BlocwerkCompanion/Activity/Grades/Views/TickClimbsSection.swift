import SwiftUI

/// "Tick climbs" on an activity that has a length and nothing ticked: the past session's sheet opens on its Where step with
/// the activity's start and length, and what is ticked there joins this activity. The Logging tab then shows the session.
struct TickClimbsSection: View {
    let detail: ActivityDetail
    let reload: () async -> Void

    @State private var showsSheet = false
    /// The sheet was closed by its buttons; nil when it was swiped away.
    @State private var closed: PastSessionModel?
    @Environment(\.activityService) private var service
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(TabBarState.self) private var bar: TabBarState?

    var body: some View {
        // The sheet hangs on the container, not on the button: the button goes once the session is open, and its
        // dismissal still has to run `finish`.
        ZStack {
            if detail.canTickClimbs(whileLogging: bar?.logging.session), service != nil {
                Button("Tick climbs") { showsSheet = true }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
        }
        .sheet(isPresented: $showsSheet, onDismiss: finish) { sheet }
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
                showsSheet = false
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
