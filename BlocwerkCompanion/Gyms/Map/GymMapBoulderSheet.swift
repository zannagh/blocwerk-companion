import SwiftUI

/// A boulder tapped on the map, in the panel: Attempt, Send and Flash to log it without leaving the map, and the way to its
/// page. As the web's sheet.
struct GymMapBoulderSheet: View {
    let model: GymMapModel
    let boulder: GymMapBoulder
    let isLoggable: Bool

    @State private var said: String?

    @Environment(MarkQueue.self) private var queue
    @Environment(TabBarState.self) private var bar: TabBarState?
    @Environment(WallLiveCenter.self) private var live

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if isLoggable, !model.isVisitor {
                logging
            }
            NavigationLink(value: WallRoute.sectionBoulder(gymId: model.gymId, sectionId: boulder.sectionId, boulderId: boulder.id)) {
                Text("Open the boulder's page")
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            Text("Drag the panel up to open it too.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        // A log that the queue has applied shows on the dots: the map is read again, quietly.
        .onChange(of: live.revision(of: boulder.sectionId)) { Task { await model.refresh() } }
    }

    @ViewBuilder
    private var logging: some View {
        let target = bar?.logging.target(gymId: model.gymId, boulderId: boulder.id)
        if let target {
            PastTickLine(target: target)
        }
        AttemptBar(climb: model.heading(of: boulder).title) { type in
            log(type, sessionId: target?.sessionId)
        }
        if let said {
            Text(said)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityIdentifier("gym-map-logged")
        }
        let failure = queue.refusals.first { $0.boulderId == boulder.id }?.message
        QueueStatus(waiting: queue.pending(for: boulder.id).count, failure: failure)
    }

    private func log(_ type: AscentType, sessionId: UUID?) {
        queue.add(
            QueuedMark(
                wallId: boulder.sectionId, boulderId: boulder.id,
                action: .logAttempt(type: type, requestId: UUID(), at: .now, laps: nil, pastSessionId: sessionId)))
        model.logged(type, on: boulder.id)
        said = "\(type.rawValue) logged"
        PushCenter.shared.noteMeaningfulAction()
    }
}
