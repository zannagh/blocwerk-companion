import SwiftUI

/// On an activity's page: whether "Save to Health" saved it, waits for it, or why not.
struct HealthSaveOutcomeNotice: View {
    let activity: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSaver) private var saver
    @State private var outcome: HealthSaveOutcome?

    var body: some View {
        VStack(alignment: .leading) {
            if let outcome {
                BWNotice(text: outcome.text, kind: outcome.isProblem ? .warning : .info)
            }
        }
        .task(id: activity) { refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .healthSaveChanged)) { _ in refresh() }
    }

    private func refresh() {
        outcome = APIHealthService.current(instances, auth).flatMap { saver.outcome(of: activity, $0) }
    }
}
