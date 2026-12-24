import SwiftUI

/// The hangboard log: set the edge and the weight, time each hang, then finish to save one session.
struct HangboardView: View {
    @Environment(\.activityService) private var service
    @Environment(AuthStore.self) private var auth
    @State private var log = HangboardLog()

    var body: some View {
        BWPage {
            BWPageTitle("Hangboard")
            if log.isFinished {
                TrainingFinishCard(
                    stats: [("\(log.sets.count)", "Sets"), (ActivityFormat.total(seconds: log.totalSeconds), "Total Time")],
                    detail: "\(log.edgeSize) mm edge" + (log.weight > 0 ? " + \(log.weight.formatted(.number.precision(.fractionLength(0...1)))) kg" : ""))
            } else {
                setup
                timer
                actions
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

    private var setup: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            StepperRow(
                title: "Edge Size (mm)", value: "\(log.edgeSize)",
                before: [("−−", { log.stepEdge(by: -2) }), ("−", { log.stepEdge(by: -1) })],
                after: [("+", { log.stepEdge(by: 1) }), ("++", { log.stepEdge(by: 2) })])
            StepperRow(
                title: "Additional Weight (kg)", value: log.weight.formatted(.number.precision(.fractionLength(1))),
                before: [("−", { log.stepWeight(by: -2.5) })], after: [("+", { log.stepWeight(by: 2.5) })])
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private var timer: some View {
        VStack(spacing: BWSpace.xxl) {
            if !log.sets.isEmpty {
                FlowRow(spacing: BWSpace.s) {
                    ForEach(Array(log.sets.enumerated()), id: \.offset) { index, seconds in
                        Text("Set \(index + 1): \(seconds.formatted(.number.precision(.fractionLength(1))))s")
                            .bwFont(.small).fontWeight(.semibold)
                            .foregroundStyle(.bwSuccessText)
                            .padding(.horizontal, BWSpace.l).padding(.vertical, BWSpace.xs)
                            .background(.bwSuccessBg, in: .rect(cornerRadius: BWRadius.sm))
                    }
                }
            }
            display
            if log.isRunning {
                Button("Stop") { log.stop() }.buttonStyle(TrainingButtonStyle(fill: .bwAccent))
            } else {
                Button("Start") { log.start() }.buttonStyle(TrainingButtonStyle(fill: .bwTrainingGo))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(.bwBgSurface, in: .rect(cornerRadius: 16))
        .bwShadow(.md)
    }

    @ViewBuilder
    private var display: some View {
        if log.isRunning {
            TimelineView(.animation(minimumInterval: 0.1)) { context in
                Text(ActivityFormat.clock(log.elapsed(at: context.date)))
                    .font(.system(size: 48, weight: .bold)).monospacedDigit().foregroundStyle(.bwTextHeading)
            }
        } else if log.sets.isEmpty {
            Text("Ready").font(.system(size: 32, weight: .bold)).foregroundStyle(.bwBorder)
        } else {
            Text("Rest").font(.system(size: 32, weight: .bold)).foregroundStyle(.bwLabelTry)
        }
    }

    @ViewBuilder
    private var actions: some View {
        if !log.sets.isEmpty, !log.isRunning {
            TrainingSetsActions(
                sync: log.sync, progress: log.progress, sets: log.sets.count,
                finishLabel: "Finish (\(log.sets.count) set\(log.sets.count == 1 ? "" : "s"))",
                isSaving: log.isSaving,
                onFinish: { Task { await log.finish(using: service, reader: auth.markReader) } },
                onDiscard: {
                    log.discard(instance: service?.cacheIdentity)
                    Task { await log.sendThrownAway(using: service, reader: auth.markReader) }
                })
        }
    }
}
