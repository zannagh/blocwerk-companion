import SwiftUI

/// "Sign in with username": the account's username (or e-mail) and password, as on the web sign-in form, then the
/// six-digit code when the account has two-factor on. The fields carry their content types, so AutoFill offers saved
/// passwords and one-time codes.
struct PasswordSignInSheet: View {
    @Environment(AuthStore.self) private var auth
    @Environment(InstanceStore.self) private var instances
    @Environment(\.dismiss) private var dismiss
    @State var model: PasswordSignInModel

    private var host: String {
        instances.active?.host() ?? "Blocwerk"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            header
            Text(explanation)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            if let message = model.message {
                BWNotice(text: message, kind: .warning)
            }
            fields
            submitButton
            Spacer(minLength: 0)
        }
        .padding(BWSpace.xxxl)
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.large])
        .interactiveDismissDisabled(model.isWorking)
        .onChange(of: model.finished) { _, finished in
            if finished {
                dismiss()
            }
        }
    }

    private var header: some View {
        HStack {
            Text(model.step == .code ? "Two-factor code" : "Sign in to \(host)")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button("Close", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .foregroundStyle(.bwTextSecondary)
                .disabled(model.isWorking)
        }
    }

    private var explanation: String {
        model.step == .code
            ? "Enter the 6-digit code from your authenticator app."
            : "Use the username or e-mail and the password of your Blocwerk account, as on the web."
    }

    @ViewBuilder
    private var fields: some View {
        @Bindable var model = model
        switch model.step {
        case .credentials:
            BWInputField(title: "Username or e-mail", text: $model.login)
                .textContentType(.username)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
            BWInputField(title: "Password", text: $model.password, isSecure: true)
                .textContentType(.password)
                .submitLabel(.go)
                .onSubmit { submit() }
        case .code:
            BWInputField(title: "6-digit code", text: $model.code)
                .textContentType(.oneTimeCode)
                .keyboardType(.numberPad)
            Button("Back") { model.back() }
                .bwFont(.secondary)
                .foregroundStyle(.bwAccent)
                .disabled(model.isWorking)
        }
    }

    private var submitButton: some View {
        Button {
            submit()
        } label: {
            if model.isWorking {
                ProgressView().tint(.bwOnAccent)
            } else {
                Text(model.step == .code ? "Verify" : "Sign in")
            }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(!model.canSubmit)
        .accessibilityLabel(model.isWorking ? "Signing in" : (model.step == .code ? "Verify code" : "Sign in to \(host)"))
    }

    private func submit() {
        Task { await model.submit(with: auth) }
    }
}
