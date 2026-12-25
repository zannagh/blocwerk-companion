import SwiftUI

/// The wall's reports opened by a link, not from Wall Settings.
struct LinkedWallReports: View {
    @State private var model: WallReportsModel

    init(wallId: UUID) {
        _model = State(initialValue: WallReportsModel(wallId: wallId))
    }

    var body: some View {
        WallReportsPage(model: model)
    }
}
