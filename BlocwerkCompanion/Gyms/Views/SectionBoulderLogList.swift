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
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.s) { facts(row); actions(row) }
                VStack(alignment: .trailing, spacing: 0) { facts(row); actions(row) }
            }
        }
        .padding(.horizontal, BWSpace.xl)
        .frame(minHeight: 44)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
    }

    private func facts(_ row: SectionLogRow) -> some View {
        HStack(spacing: BWSpace.m) {
            if row.isWaiting {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityLabel("Waiting to send")
            }
            Text(row.time()).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    private func actions(_ row: SectionLogRow) -> some View {
        HStack(spacing: 0) {
            // One that is not listed yet has no id to change; its day is changed once it is in the list.
            if !row.isQueued {
                ChangeDayButton(target: ClimbMoveTarget(id: row.id, kind: .attempt, type: row.type))
            }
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
    }
}
