import SwiftUI

/// Today's project with its log buttons, or the way to choose one on the session's wall.
struct SessionProjectCard: View {
    let session: ClimbingSession
    let wallId: UUID
    @Binding var toast: String?
    let clear: () async -> Void

    @Environment(MarkQueue.self) private var queue
    @Environment(\.openOnWalls) private var openOnWalls

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text("Today's project")
                .bwFont(.overline)
                .foregroundStyle(.bwTextSecondary)
                .accessibilityAddTraits(.isHeader)
            if let project = session.project.project {
                content(project)
            } else {
                Button("+ Set project for the day") {
                    openOnWalls?(WallRequest(wallId: wallId, page: .boulders))
                }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xxl)
    }

    @ViewBuilder
    private func content(_ project: SessionProject) -> some View {
        HStack(spacing: BWSpace.m) {
            Text(project.name).bwFont(.sectionTitle).foregroundStyle(.bwTextHeading).lineLimit(2)
            if let grade = LapGrades.label(project.grade, lapGrades: project.lapGrades), !grade.isEmpty {
                BWGradePill(grade: grade)
            }
            Spacer(minLength: 0)
            Button("Open →") {
                openOnWalls?(WallRequest(wallId: project.wallId, page: .boulders, boulderId: project.boulderId))
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .accessibilityLabel("Open \(project.name)")
        }
        CircuitAttemptBar(grade: project.grade, lapGrades: project.lapGrades) { type, laps in
            queue.add(QueuedMark(
                wallId: project.wallId, boulderId: project.boulderId,
                action: .logAttempt(type: type, requestId: UUID(), at: .now, laps: laps)))
            toast = "\(type.rawValue) logged"
        }
        // Another project starts at one lap again.
        .id(project.boulderId)
        QueueStatus(
            waiting: queue.pending(for: project.boulderId).count,
            failure: queue.refusals.first { $0.boulderId == project.boulderId }?.message)
        Button("Remove project") { Task { await clear() } }
            .bwFont(.small)
            .frame(minHeight: 44)
    }
}
