import SwiftUI

/// A past session that is open for logging: its day and place, the boulders to tick, what was ticked, the grades to add,
/// "Finish logging", and "Change day or length".
struct LoggingPage: View {
    let session: ClimbingSession
    let service: (any ActivityService)?

    @Environment(TabBarState.self) private var bar
    @Environment(MarkQueue.self) private var queue: MarkQueue?
    @Environment(\.openGym) private var openGym
    @Environment(\.openOnWalls) private var openOnWalls
    @State private var addsByGrade = false

    var body: some View {
        BWPage {
            BWPageTitle("Logging")
            LoggingCard(session: session)
            if let tick = tickAction {
                Button("Tick boulders" + (session.placeName.map { " at \($0)" } ?? ""), action: tick)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            LoggingTickedCard(session: session, service: service, zone: bar.dayZone)
            if service != nil {
                Button("Add by grade") { addsByGrade = true }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            if let error = bar.logging.error {
                BWNotice(text: error, kind: .danger)
            }
            Button(bar.logging.isFinishing ? "Finishing..." : "Finish logging") {
                Task { await bar.logging.finish(using: service) }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(bar.logging.isFinishing)
            // Under the red button, so "Finish logging" stays where it was.
            if let target = SessionTimeTarget(session) {
                ChangeSessionTimeButton(target: target)
            }
        }
        .changesSessionTime {
            if let service {
                await bar.logging.refresh(using: service)
            }
        }
        .sheet(isPresented: $addsByGrade) {
            if let service {
                LoggingGradeSheet(session: session, service: service, queue: queue)
            }
        }
    }

    /// Opens the place of the session on the Walls tab: its gym, or its wall's boulders.
    private var tickAction: (() -> Void)? {
        if let gymId = session.gymId, let openGym {
            return { openGym(gymId) }
        }
        if let wallId = session.wallId, let openOnWalls {
            return { openOnWalls(WallRequest(wallId: wallId, page: .boulders)) }
        }
        return nil
    }
}
