import SwiftUI

/// "Your logs" of a section's boulder, newest first, each with a × where it can be deleted or taken back. Nothing
/// without a log.
struct SectionBoulderLogList: View {
    let rows: [SectionLogRow]
    let takeBack: (UUID) -> Void
    let delete: (UUID) -> Void

    @State private var taps = DeleteTaps()

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Your logs")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                ForEach(rows) { row($0) }
            }
            .onChange(of: rows.map(\.id)) { taps.listMoved() }
        }
    }

    private func row(_ row: SectionLogRow) -> some View {
        HStack(spacing: BWSpace.m) {
            ResultBadge(result: row.type.rawValue)
            Spacer(minLength: 0)
            if row.isWaiting {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityLabel("Waiting to sync")
            }
            Text(row.time()).bwFont(.small).foregroundStyle(.bwTextSecondary)
            // One that was sent but is not listed yet has no id to delete by.
            if !row.isQueued || row.isWaiting {
                Button("Delete this \(row.type.rawValue.lowercased())", systemImage: "xmark") {
                    taps.take { row.isWaiting ? takeBack(row.id) : delete(row.id) }
                }
                .labelStyle(.iconOnly)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.bwTextSecondary)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, BWSpace.xl)
        .frame(minHeight: 44)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
    }
}
