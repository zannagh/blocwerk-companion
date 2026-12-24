import SwiftUI

/// The report's first step: why, an optional note, and Send.
struct ReportComposeStep: View {
    @Bindable var model: ReportModel
    let send: () -> Void

    var body: some View {
        Text(Self.audience(for: model.target.kind))
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
        VStack(spacing: 0) {
            ForEach(ReportReason.pickable) { reason in
                ReportReasonRow(reason: reason, isSelected: model.reason == reason) { model.reason = reason }
                if reason != ReportReason.pickable.last {
                    Divider()
                }
            }
        }
        .bwCard(padding: BWSpace.l)
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Note (optional)")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            TextField("What is wrong with it?", text: $model.note, axis: .vertical)
                .lineLimit(3...6)
                .bwFont(.body)
                .padding(BWSpace.l)
                .background(.bwInputBg, in: .rect(cornerRadius: BWRadius.md))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
                .onChange(of: model.note) { _, note in
                    if ReportBody.length(note) > ReportBody.noteLimit {
                        model.note = ReportBody.clipped(note)
                    }
                }
            Text("\(ReportBody.length(model.note)) of \(ReportBody.noteLimit)")
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
        }
        Button(action: send) {
            if model.isWorking {
                ProgressView().tint(.bwOnAccent)
            } else {
                Text("Send report")
            }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(!model.canSend)
        .accessibilityLabel(model.isWorking ? "Sending the report" : "Send report")
    }

    /// A report about a gym goes to the operator alone, who sees who sent it.
    static func audience(for kind: ReportKind) -> String {
        kind == .gym
            ? "The operator of this Blocwerk instance sees your report."
            : "The wall's admins and the operator of this Blocwerk instance see your report. They are not told who sent it."
    }
}
