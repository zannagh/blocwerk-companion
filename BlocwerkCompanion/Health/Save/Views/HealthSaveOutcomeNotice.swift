import SwiftUI

/// On an activity's page: whether "Save to Health" saved it, with about how much energy, waits for it, or why not.
struct HealthSaveOutcomeNotice: View {
    let activity: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSaver) private var saver
    @State private var outcome: HealthSaveOutcome?
    @State private var energy: Int?

    var body: some View {
        VStack(alignment: .leading) {
            if let outcome {
                BWNotice(text: text(outcome), kind: outcome.isProblem ? .warning : .info)
            }
        }
        .task(id: activity) { refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .healthSaveChanged)) { _ in refresh() }
    }

    private func refresh() {
        let service = APIHealthService.current(instances, auth)
        outcome = service.flatMap { saver.outcome(of: activity, $0) }
        energy = service.flatMap { saver.energy(of: activity, $0) }
    }

    private func text(_ outcome: HealthSaveOutcome) -> String {
        guard outcome == .saved, let energy else {
            return outcome.text
        }
        return "Saved to Apple Health as a climbing workout, about \(energy) kcal (estimated)."
    }
}
