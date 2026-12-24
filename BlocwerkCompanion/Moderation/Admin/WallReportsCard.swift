import SwiftUI

/// Wall Settings › Reports: how many reports wait, and the queue. Reports about the wall's own admins go to the
/// operator only and never show here.
struct WallReportsCard: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @State private var model: WallReportsModel

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: WallReportsModel(wallId: wallId))
    }

    var body: some View {
        if service != nil {
            BWCard(title: "Reports") {
                NavigationLink {
                    WallReportsPage(model: model)
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .systemSwipeBack()
                } label: {
                    SettingsLinkRow(title: summary)
                }
                .buttonStyle(.plain)
            }
            .task { await model.load(from: service) }
        }
    }

    private var service: (any WallModerationService)? {
        WallModerationServices.current(instances: instances)
    }

    private var summary: String {
        guard model.reports != nil else {
            return "Reports"
        }
        switch model.openCount {
        case 0: return "No open reports"
        case 1: return "1 open report"
        default: return "\(model.openCount) open reports"
        }
    }
}
