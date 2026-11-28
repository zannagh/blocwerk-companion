import SwiftUI

/// The counts under the wall photo; a dash where the data is not available. Boulders and Members lead to their
/// pages, as the web's tiles do.
struct WallStatsBar: View {
    let holds: Int?
    let boulders: Int?
    let members: Int?
    let open: (WallPage) -> Void

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            BWStatTile(value: text(holds), label: "Holds")
            Button { open(.boulders) } label: { BWStatTile(value: text(boulders), label: "Boulders") }
                .buttonStyle(.plain)
            Button { open(.members) } label: { BWStatTile(value: text(members), label: "Members") }
                .buttonStyle(.plain)
        }
    }

    private func text(_ count: Int?) -> String {
        count.map(String.init) ?? "–"
    }
}
