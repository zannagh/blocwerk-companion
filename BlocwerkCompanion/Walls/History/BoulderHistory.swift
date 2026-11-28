import SwiftUI

/// "History" on the boulder page, as on the web: the goes on the boulder newest first (everyone's where the instance
/// lists them, else the reader's), × on the reader's own. Hidden before the first go.
struct BoulderHistory: View {
    let entries: [HistoryEntry]
    let delete: (HistoryEntry) -> Void

    var body: some View {
        if !entries.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("History")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                ForEach(entries) { entry in
                    HistoryRow(entry: entry) { delete(entry) }
                }
            }
        }
    }
}
