import SwiftUI

/// What `GymReportsPage` shows once it knows where to read, in the website's words.
struct GymReportsContent: View {
    private let service: any GymService
    @State private var model: GymReportsModel
    @State private var barring: GymBarSubject?

    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances

    init(gymId: UUID, service: any GymService) {
        self.service = service
        _model = State(initialValue: GymReportsModel(gymId: gymId, service: service))
    }

    var body: some View {
        BWPage {
            if let gym = model.gym {
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    BWPageTitle("Reports")
                    Text(gym.name).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                }
                if model.isUnsupported {
                    unsupported
                } else {
                    loaded
                }
            } else if model.isMissing {
                BWPageTitle("Reports")
                BWEmptyState(message: "Gym not found.")
            } else if let error = model.readError {
                BWEmptyState(title: "The reports are not available", message: error) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .refreshable { await model.load() }
        // Also once more when the page comes back from a boulder that was opened here.
        .task(id: model.openOnly) { await model.load() }
        .sheet(item: $barring) { GymBarSheet(subject: $0, gymId: model.gymId, service: service) }
        .onChange(of: model.error) { announce(model.error) }
        .onChange(of: model.removed) { announce(model.removed.map { Self.done($0) }) }
    }

    @ViewBuilder
    private var loaded: some View {
        Text("What climbers reported in this gym's sections. You don't see who reported it or who it is by.")
            .bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        Toggle("Open reports only", isOn: $model.openOnly)
            .toggleStyle(.switch)
            .bwFont(.body)
            .foregroundStyle(.bwText)
            .disabled(model.isBusy)
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let error = model.readError {
            BWNotice(text: error, kind: .danger)
        }
        if let removed = model.removed {
            BWNotice(text: Self.done(removed), kind: .success)
            if isAdmin {
                Button("Bar whoever it was by") { barring = GymBarSubject(removed) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        if model.reports.isEmpty {
            BWEmptyState(message: model.openOnly ? "No open reports." : "No reports.")
        }
        ForEach(model.reports) { report in
            GymReportRow(
                gymId: model.gymId, report: report, isBusy: model.isBusy,
                keep: { Task { await model.keep(report) } },
                remove: { Task { await model.remove(report) } },
                bar: isAdmin ? { barring = GymBarSubject(report) } : nil)
        }
    }

    private var isAdmin: Bool { model.gym?.isAdmin == true }

    /// An older instance: its website has the reports.
    @ViewBuilder
    private var unsupported: some View {
        BWEmptyState(message: "This instance shows a gym's reports on the web only.")
        if let url = instances.pageURL(WallRoute.gymReports(model.gymId).webPath) {
            Button("Open on the web") { openURL(url) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .accessibilityHint("Opens the browser")
        }
    }

    private static func done(_ removed: GymReport) -> String {
        removed.isBoulder ? "Taken down." : "Deleted."
    }

    private func announce(_ words: String?) {
        if let words {
            AccessibilityNotification.Announcement(words).post()
        }
    }
}
