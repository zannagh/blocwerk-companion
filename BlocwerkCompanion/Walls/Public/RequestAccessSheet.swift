import SwiftUI

/// An optional note to the wall's admins and what they will see of the reader; below app API 1.28.0 a name to show
/// them instead. The limits are the server's.
struct RequestAccessSheet: View {
    @Bindable var model: AccessRequestModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                HStack {
                    Text("Request access")
                        .bwFont(.sectionTitle)
                        .foregroundStyle(.bwTextHeading)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly)
                        .foregroundStyle(.bwTextSecondary)
                        .disabled(model.isSending)
                }
                if let message = model.message {
                    BWNotice(text: message, kind: .warning)
                }
                if let account = model.shownAccount {
                    RequesterAccountPreview(account: account)
                }
                field("Note (optional)", text: $model.note, prompt: "Why you would like to join", lines: 3...6)
                if model.shownAccount == nil {
                    field("Name to show the admins (optional)", text: $model.shownName, prompt: "Your first name", lines: 1...1)
                    Text("The admins see this name only when your account does not share its info on public walls.")
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
                Button {
                    Task {
                        if await model.send() {
                            dismiss()
                        }
                    }
                } label: {
                    if model.isSending {
                        ProgressView().tint(.bwOnAccent)
                    } else {
                        Text("Send request")
                    }
                }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.isSending)
            }
            .padding(BWSpace.xxxl)
        }
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.large])
        .interactiveDismissDisabled(model.isSending)
    }

    private func field(_ title: String, text: Binding<String>, prompt: String, lines: ClosedRange<Int>) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(title)
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(lines)
                .bwFont(.body)
                .padding(BWSpace.l)
                .background(.bwInputBg, in: .rect(cornerRadius: BWRadius.md))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
        }
    }
}
