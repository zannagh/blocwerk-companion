import SwiftUI

/// The pull-up log: count reps, close each set, then finish to save one session.
struct PullupsView: View {
    @Environment(\.activityService) private var service
    @Environment(AuthStore.self) private var auth
    @State private var log = PullupLog()

    var body: some View {
        BWPage {
            BWPageTitle("Pull-ups")
            if log.isFinished {
                TrainingFinishCard(
                    stats: [("\(log.sets.count)", "Sets"), ("\(log.totalReps)", "Total Reps")],
                    detail: log.weight > 0 ? "+ \(log.weight.formatted(.number.precision(.fractionLength(0...1)))) kg" : "Bodyweight")
            } else {
                StepperRow(
                    title: "Additional Weight (kg)", value: log.weight.formatted(.number.precision(.fractionLength(1))),
                    before: [("−", { log.stepWeight(by: -2.5) })], after: [("+", { log.stepWeight(by: 2.5) })])
                    .bwCard(padding: BWSpace.xxl)
                reps
                finishButtons
            }
        }
        .bwToast(Bindable(log).notice)
        .task(id: seat) {
            if let seat {
                log.open(for: seat)
                await log.sendThrownAway(using: service, reader: auth.markReader)
                await log.autosave(using: service, reader: auth.markReader)
            }
        }
        .onChange(of: log.progress) {
            Task { await log.autosave(using: service, reader: auth.markReader) }
        }
    }

    private var seat: TrainingSeat? {
        service.map { TrainingSeat(instance: $0.cacheIdentity, reader: auth.markReader) }
    }

    private var reps: some View {
        VStack(spacing: BWSpace.xxl) {
            if !log.sets.isEmpty {
                FlowRow(spacing: BWSpace.m) {
                    ForEach(Array(log.sets.enumerated()), id: \.offset) { index, reps in
                        VStack(spacing: 0) {
                            Text("Set \(index + 1)").bwFont(.caption).fontWeight(.semibold).foregroundStyle(.bwTextSecondary)
                            Text("\(reps) reps").bwFont(.body).fontWeight(.bold).foregroundStyle(.bwSuccessText)
                        }
                        .padding(.vertical, BWSpace.m).padding(.horizontal, 14)
                        .background(.bwSuccessBg, in: .rect(cornerRadius: BWRadius.small))
                    }
                }
            }
            VStack(spacing: BWSpace.xs) {
                Text("Set \(log.sets.count + 1)").bwFont(.small).fontWeight(.semibold).foregroundStyle(.bwTextSecondary)
                Text("\(log.currentReps)")
                    .font(.system(size: 64, weight: .bold)).monospacedDigit().foregroundStyle(.bwTextHeading)
            }
            Button("Add Rep") { log.addRep() }
                .buttonStyle(TrainingButtonStyle(fill: .bwTrainingGo, size: 22.4, padding: 24))
            if log.currentReps > 0 {
                HStack(spacing: BWSpace.m) {
                    Button("Finish Set (\(log.currentReps) rep\(log.currentReps == 1 ? "" : "s"))") { log.finishSet() }
                        .buttonStyle(TrainingButtonStyle(fill: .bwSecondaryTint, size: 16, padding: 14, radius: BWRadius.md))
                    Button("Undo") { log.undoRep() }.buttonStyle(BWSecondaryButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(.bwBgSurface, in: .rect(cornerRadius: 16))
        .bwShadow(.md)
    }

    @ViewBuilder
    private var finishButtons: some View {
        if !log.sets.isEmpty, log.currentReps == 0 {
            TrainingSetsActions(
                sync: log.sync, progress: log.progress, sets: log.sets.count,
                finishLabel: "Finish (\(log.sets.count) set\(log.sets.count == 1 ? "" : "s"), \(log.totalReps) reps)",
                isSaving: log.isSaving,
                onFinish: { Task { await log.finish(using: service, reader: auth.markReader) } },
                onDiscard: {
                    log.discard(instance: service?.cacheIdentity)
                    Task { await log.sendThrownAway(using: service, reader: auth.markReader) }
                })
        }
    }
}
