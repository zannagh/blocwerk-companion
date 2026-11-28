import SwiftUI

/// "You have an unsent session": sets that were logged but not saved (a refused save, or being signed out), with a
/// link back to the log that holds them.
struct UnsentTrainingNotice: View {
    @Environment(\.activityService) private var service
    @State private var kinds: [TrainingKind] = []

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
        }
        .onAppear(perform: refresh)
        .task(id: service?.cacheIdentity) { refresh() }
    }

    private func refresh() {
        guard let instance = service?.cacheIdentity else {
            kinds = []
            return
        }
        let store = TrainingDraftStore()
        kinds = [TrainingKind.hangboard, .pullups].filter { store.hasDraft(kind: $0, instance: instance) }
    }
}
