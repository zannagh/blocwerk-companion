import SwiftUI

/// The live session: how long and where, today's project or the grades to log, what was logged, and ending it.
struct SessionPage: View {
    let session: ClimbingSession
    let service: (any ActivityService)?

    @Environment(TabBarState.self) private var bar
    @Environment(\.goToWalls) private var goToWalls
    @Environment(MarkQueue.self) private var queue: MarkQueue?
    @State private var toast: String?
    @State private var confirmsEnd = false

    var body: some View {
        ScrollViewReader { proxy in
            BWPage {
                BWPageTitle(title: "Session") {
                    if let goToWalls {
                        Button("All walls", action: goToWalls)
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                }
                SessionPlaceButton(session: session)
                SessionTimeCard(session: session)
                SessionClosingNotice(closesAt: session.closesAt) { await bar.keep(with: service) }
                if session.project != .unsupported, let wallId = session.wallId {
                    SessionProjectCard(session: session, wallId: wallId, toast: $toast) { await bar.setProject(nil, with: service) }
                }
                if session.wallId == nil, let service {
                    GradeLogCard(service: service, gymId: session.gymId, queue: queue) { proxy.scrollTo(GradeLogCard.answer) }
                        .id(session.id)
                }
                if let notice = bar.sessionNotice {
                    BWNotice(text: notice, kind: .danger)
                }
                SessionLogCard(service: service, zone: bar.dayZone)
                if let error = bar.endError {
                    BWNotice(text: error, kind: .danger)
                }
                Button(bar.isEnding ? "Ending..." : "End session") { confirmsEnd = true }
                    .buttonStyle(BWDangerButtonStyle(fullWidth: true))
                    .disabled(bar.isEnding)
                    .confirmationDialog("End this session?", isPresented: $confirmsEnd, titleVisibility: .visible) {
                        Button("End session", role: .destructive) {
                            Task { await bar.finish(with: service) }
                        }
                    }
            }
        }
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
        .bwToast($toast)
    }
}
