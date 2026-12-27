import SwiftUI

struct ActivityDetailContent: View {
    let detail: ActivityDetail
    let model: ActivityDetailViewModel
    let save: (Int) async -> Void
    let saveEffort: (Int?) async -> Void
    let saveRating: (Int?) async -> Void
    var reload: () async -> Void = {}
    /// The day the list showed; the title falls back to the start time's day.
    var day: CalendarDay?
    /// Deletes a hangboard or pull-up row; nil offers no delete.
    var deleteTraining: ((TrainingKind, UUID) -> Void)?

    @State private var ticksClimbs = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(title)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                Text(subtitle)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            if let target = ActivitySessionRef.timeTarget(of: detail.sessions) {
                ChangeSessionTimeButton(target: target)
            }
            DurationEditorCard(detail: detail, model: model, save: save)
            if detail.timeSource != nil {
                HealthActivityCard(detail: detail, reload: reload)
            }
            HealthSaveOutcomeNotice(activity: detail.id)
            HealthAttemptsRewriteCard(activity: detail.id, logged: detail.boulders.reduce(0) { $0 + $1.attemptCount })
            EffortSection(effort: detail.effort, model: model, save: saveEffort)
            SessionRatingSection(rating: detail.sessionRating, model: model, save: saveRating)
            TickClimbsSection(detail: detail, presented: $ticksClimbs)
            if detail.isEmpty {
                Text("No items recorded for this activity.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            } else {
                SummaryGroups(
                    boulders: detail.boulders, hangboard: detail.hangboard, pullups: detail.pullups,
                    deleteHangboard: deleteTraining.map { delete in { delete(.hangboard, $0) } },
                    deletePullups: deleteTraining.map { delete in { delete(.pullups, $0) } })
            }
            if let error = model.trainingError {
                BWNotice(text: error, kind: .danger)
            }
        }
        .modifier(TickClimbsSheet(detail: detail, reload: reload, presented: $ticksClimbs))
    }

    private var title: String {
        day.map(ActivityFormat.dayTitle) ?? ActivityFormat.formatted(detail.startedAt, "EEEE, d MMM yyyy", in: .gmt)
    }

    private var subtitle: String {
        "Started " + ActivityFormat.formatted(detail.startedAt, "HH:mm") + (detail.wallName.map { " · \($0)" } ?? detail.gymName.map { " · TopLogger · \($0)" } ?? "")
    }
}
