import SwiftUI

/// In the settings: what the last run did with the recent sessions, and why it did not get everything done.
struct HealthSaveLastRun: View {
    /// Enough to find today's and yesterday's sessions.
    private static let shown = 5

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.healthSaver) private var saver
    @State private var entries: [HealthSaveEntry] = []
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            ForEach(Array(entries.prefix(Self.shown).enumerated()), id: \.offset) { _, entry in
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    Text(entry.start.formatted(date: .abbreviated, time: .shortened))
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                    Text(entry.outcome.text)
                        .bwFont(.small)
                        .foregroundStyle(entry.outcome.isProblem ? Color.bwWarningText : Color.bwTextHeading)
                }
            }
            if let problem {
                BWNotice(text: "The last try did not get everything done: \(problem)", kind: .warning)
            }
        }
        .task { refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .healthSaveChanged)) { _ in refresh() }
    }

    private func refresh() {
        guard let service = APIHealthService.current(instances, auth) else {
            entries = []
            problem = nil
            return
        }
        let last = saver.lastRun(service)
        entries = last.entries
        problem = last.problem
    }
}
