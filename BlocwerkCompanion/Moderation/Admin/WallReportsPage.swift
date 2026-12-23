import SwiftUI

/// The wall's report queue: reason, note and the reported text, with Remove and Dismiss. Who reported is never shown.
struct WallReportsPage: View {
    let model: WallReportsModel

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        @Bindable var model = model
        BWPage {
            BWBackTitle(title: "Reports")
            Text("Please act as soon as possible: remove what breaks the community rules, or dismiss the report. Remove "
                + "a person from the wall on the Members page.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            Toggle("Show handled reports", isOn: $model.showsAll)
                .bwFont(.body)
                .tint(.bwAccent)
            if let failure = model.failure {
                BWNotice(text: failure, kind: .warning)
            }
            list
        }
        .bwTopBar()
        .task(id: model.showsAll) { await model.load(from: service) }
        .refreshable { await model.load(from: service) }
    }

    @ViewBuilder
    private var list: some View {
        if let reports = model.reports {
            if reports.isEmpty {
                BWEmptyState(title: "Nothing to look at", message: model.showsAll ? "No reports on this wall." : "No open reports.")
            } else {
                VStack(spacing: BWSpace.m) {
                    ForEach(reports) { report in
                        WallReportRow(
                            report: report, isWorking: model.working == report.id,
                            remove: { Task { await model.remove(report, with: service) } },
                            dismiss: { Task { await model.dismiss(report, with: service) } })
                    }
                }
            }
        } else if model.failure == nil {
            BWLoadingText()
        }
    }

    private var service: (any WallModerationService)? {
        WallModerationServices.current(instances: instances)
    }
}
