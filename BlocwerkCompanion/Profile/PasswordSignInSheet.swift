import SwiftUI

/// "Sign in with username": the account's username (or e-mail) and password, as on the web sign-in form, then the
/// six-digit code, or a recovery code, when the account has two-factor on. The fields carry their content types, so AutoFill offers saved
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
        ScrollViewReader { reader in
            ScrollView {
                content
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: model.message) { _, message in
                // With large text the reason would stay out of sight.
                if message != nil {
                    withAnimation { reader.scrollTo(Self.reason, anchor: .top) }
                }
            }
        }
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.large])
        .interactiveDismissDisabled(model.isWorking)
        .onChange(of: model.finished) { _, finished in
            if finished {
                dismiss()
            }
        }
    }

    private static let reason = "reason"

    private var content: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            header
            if let explanation {
                Text(explanation)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            if let message = model.message {
                BWNotice(text: message, kind: .warning).id(Self.reason)
            }
            fields
            submitButton
        }
        .padding(BWSpace.xxxl)
    }

    private var header: some View {
        HStack {
            Text(title)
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

    private var title: String {
        switch model.step {
        case .credentials: "Sign in to \(host)"
        case .code: "Two-factor code"
        case .recoveryCode: "Recovery code"
        case .browser: "Last recovery code"
        }
    }

    private var explanation: String? {
        switch model.step {
        case .credentials: "Use the username or e-mail and the password of your Blocwerk account, as on the web."
        case .code: "Enter the 6-digit code from your authenticator app."
        case .recoveryCode:
            "Enter one of your recovery codes. Each works once. The last one works only in the browser, where it switches two-factor off as well."
        case .browser: nil
        }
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
            link("Use a recovery code instead") { model.switchCode() }
            link("Back") { model.back() }
        case .recoveryCode:
            BWInputField(title: "Recovery code", text: $model.code)
                .keyboardType(.asciiCapable)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { submit() }
            link("Use the authenticator app instead") { model.switchCode() }
            link("Back") { model.back() }
        case .browser:
            EmptyView()
        }
    }

    private func link(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).multilineTextAlignment(.leading) }
            .bwFont(.secondary)
            .foregroundStyle(.bwAccent)
            .disabled(model.isWorking)
    }

    @ViewBuilder
    private var submitButton: some View {
        if model.step == .browser {
            Button("Sign in with the browser") {
                auth.prepareSignIn()
                dismiss()
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        } else {
            sendButton
        }
    }

    private var sendButton: some View {
        Button {
            submit()
        } label: {
            if model.isWorking {
                ProgressView().tint(.bwOnAccent)
            } else {
                Text(model.step == .credentials ? "Sign in" : "Verify")
            }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(!model.canSubmit)
        .accessibilityLabel(model.isWorking ? "Signing in" : (model.step == .credentials ? "Sign in to \(host)" : "Verify code"))
    }

    private func submit() {
        Task { await model.submit(with: auth) }
    }
}
