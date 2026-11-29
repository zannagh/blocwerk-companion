import SwiftUI

/// The summary numbers of a result, two to a row.
struct StatGrid: View {
    let items: [(label: String, value: String)]

    var body: some View {
        if !DebugLaunch.hidesStats {
            grid
        }
    }

    private var grid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: BWSpace.l), GridItem(.flexible())], spacing: BWSpace.l) {
            ForEach(items.indices, id: \.self) { index in
                BWStatTile(value: items[index].value, label: items[index].label)
            }
        }
    }
}
