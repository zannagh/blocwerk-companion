import SwiftUI

/// The web's Peek: another boulder's holds on the wall, in a sheet, without leaving the page.
struct VariantPeekSheet: View {
    let wallId: UUID
    let boulder: BouldersDocumentBoulder
    let data: WallData

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            BWPage {
                let grid = WallPanelGrid(wall: data.wall, holds: data.holds)
                let holds = BoulderHolds(boulder: boulder, holds: data.holds, grid: grid)
                if holds.panels.isEmpty && grid.panels.count > 1 || holds.roles.isEmpty {
                    BWNotice(text: "This boulder's holds can't be shown on the wall.", kind: .info)
                } else {
                    PanelViewer(
                        wallId: wallId, grid: grid, start: grid.start(for: Set(holds.roles.keys)), roles: holds.roles,
                        stepsTo: holds.panels)
                }
            }
            .navigationTitle(boulder.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
