import SwiftUI

/// The counts under the wall photo; a dash where the data is not available.
struct WallStatsBar: View {
    let holds: Int?
    let boulders: Int?

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            BWStatTile(value: holds.map(String.init) ?? "–", label: "Holds")
            BWStatTile(value: boulders.map(String.init) ?? "–", label: "Boulders")
        }
    }
}
