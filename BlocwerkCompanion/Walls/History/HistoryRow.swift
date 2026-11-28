import SwiftUI

/// One go: its type as a coloured tag, who, when, and × to delete one's own.
struct HistoryRow: View {
    let entry: HistoryEntry
    let delete: () -> Void

    var body: some View {
        HStack(spacing: BWSpace.l) {
            Text(entry.type.rawValue)
                .bwFont(.overline)
                .foregroundStyle(colour)
                .padding(.vertical, BWSpace.xxs)
                .padding(.horizontal, BWSpace.s)
                .background(colour.opacity(0.12), in: .rect(cornerRadius: 4))
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(entry.who).bwFont(.secondary).foregroundStyle(.bwText)
                if entry.isWaiting {
                    Text("Waiting to sync").bwFont(.caption).foregroundStyle(.bwTextSecondary)
                }
            }
            Spacer(minLength: 0)
            Text(entry.at.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(Locale(identifier: "en_US"))))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button("Delete this log", systemImage: "xmark", action: delete)
                .labelStyle(.iconOnly)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.bwTextSecondary)
                .frame(width: 44, height: 44)
                .opacity(entry.canDelete ? 1 : 0)
                .disabled(!entry.canDelete)
        }
        .padding(.leading, BWSpace.xl)
        .padding(.vertical, BWSpace.xxs)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
        .accessibilityElement(children: .contain)
    }

    private var colour: Color {
        switch entry.type {
        case .attempt: .bwLabelTry
        case .send: .bwLabelSend
        case .flash: .bwLabelFlash
        }
    }
}
