import SwiftUI

/// "History" on the boulder page: the reader's goes, newest first, each with × to delete it (as on the web, where
/// the delete button is on the reader's own rows). Hidden before the first go.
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
