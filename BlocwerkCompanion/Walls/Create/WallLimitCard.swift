import SwiftUI

/// In the form's place at the limit of walls of one's own: how it stands, and asking for one more. The words are the
/// website's.
struct WallLimitCard: View {
    @Bindable var model: WallLimitModel
    let allowance: WallAllowance
    let service: (any WallAdminService)?

    private static let waiting = "Your request for another wall is waiting for an administrator."
    private static let question = "Why do you need another wall? One sentence is enough."

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(allowance.limitWords).bwFont(.body).foregroundStyle(.bwText)
            if model.isWaiting {
                BWNotice(text: Self.waiting, kind: .success)
            } else {
                ask
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
        .onChange(of: model.isWaiting, initial: true) { _, isWaiting in
            if isWaiting {
                AccessibilityNotification.Announcement(Self.waiting).post()
            }
        }
        .onChange(of: model.error) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error).post()
            }
        }
    }

    @ViewBuilder
    private var ask: some View {
        if let declined = allowance.request?.declinedWords {
            Text(declined).bwFont(.secondary).foregroundStyle(.bwText)
        }
        Text("For another one, ask here.").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        Text(Self.question).bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
        TextField("", text: $model.reason, axis: .vertical)
            .lineLimit(2...6)
            .bwFont(.body)
            .padding(BWSpace.l)
            .background(.bwInputBg, in: .rect(cornerRadius: BWRadius.md))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
            .accessibilityLabel(Self.question)
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        Button("Ask for another wall") {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            Task { await model.ask(service) }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(!model.canAsk)
    }
}
