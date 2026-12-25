import SwiftUI

/// The wall's reports opened by a link, not from Wall Settings.
struct LinkedWallReports: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(WallNavigator.self) private var navigator
    @State private var model: WallReportsModel

    init(wallId: UUID) {
        _model = State(initialValue: WallReportsModel(wallId: wallId))
    }

    var body: some View {
        WallReportsPage(model: model)
            // Another notification while the page is open: there is a new report.
            .onChange(of: navigator.openings) {
                Task { await model.load(from: WallModerationServices.current(instances: instances)) }
            }
    }
}
