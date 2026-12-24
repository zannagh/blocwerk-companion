import SwiftUI

/// "You have an unsent session": sets that were logged but not saved (a refused save, or being signed out), with a
/// link back to the log that holds them. Below, the sessions the instance refused.
struct UnsentTrainingNotice: View {
    @Environment(\.activityService) private var service
    @Environment(AuthStore.self) private var auth
    @State private var kinds: [TrainingKind] = []
    @State private var refused: [StoredTrainingDraft] = []

    var body: some View {
        VStack(spacing: BWSpace.m) {
            ForEach(kinds, id: \.self) { kind in
                NavigationLink(value: kind == .hangboard ? ActivityRoute.hangboard : ActivityRoute.pullups) {
                    BWNotice(
                        text: "Your \(kind == .hangboard ? "hangboard" : "pull-up") session was not saved. Tap to save it.",
                        kind: .warning)
                }
                .buttonStyle(.plain)
            }
            ForEach(refused) { RefusedTrainingCard(draft: $0) }
        }
        .onAppear(perform: refresh)
        .task(id: seat) { refresh() }
        // The last set may still be on its way when the log is closed.
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
            refresh()
        }
    }

    private var seat: TrainingSeat? {
        service.map { TrainingSeat(instance: $0.cacheIdentity, reader: auth.markReader) }
    }

    private func refresh() {
        guard let seat else {
            (kinds, refused) = ([], [])
            return
        }
        DebugLaunch.keepRefusedTraining(for: seat)
        let store = TrainingDraftStore()
        let found = TrainingKind.allCases.filter { store.hasDraft(kind: $0, instance: seat.instance, reader: seat.reader) }
        if found != kinds {
            kinds = found
        }
        let left = store.refused(instance: seat.instance, reader: seat.reader)
        if left != refused {
            refused = left
        }
    }
}
