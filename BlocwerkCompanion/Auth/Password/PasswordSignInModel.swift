import Foundation
import Observation

/// The "Sign in with username" sheet: the username (or e-mail) and password, then the code when the instance asks for
/// one. The password lives only here, and only until the sheet closes.
@MainActor
@Observable
final class PasswordSignInModel: Identifiable {
    enum Step: Equatable {
        case credentials
        case code
    }

    var login = ""
    var password = ""
    var code = ""
    private(set) var step = Step.credentials
    private(set) var message: String?
    private(set) var isWorking = false
    /// Signed in: the sheet closes.
    private(set) var finished = false

    init(login: String = "", step: Step = .credentials, message: String? = nil) {
        self.login = login
        self.step = step
        self.message = message
    }

    var canSubmit: Bool {
        guard !isWorking, !trimmedLogin.isEmpty, !password.isEmpty else {
            return false
        }
        return step == .credentials || trimmedCode.count == 6
    }

    func submit(with auth: AuthStore) async {
        guard canSubmit else {
            return
        }
        isWorking = true
        message = nil
        defer { isWorking = false }
        do {
            try await auth.signInWithPassword(login: trimmedLogin, password: password, totpCode: step == .code ? trimmedCode : nil)
            password = ""
            code = ""
            finished = true
        } catch {
            refused(error)
        }
    }

    /// From the code back to the username and password.
    func back() {
        step = .credentials
        code = ""
        message = nil
    }

    private func refused(_ error: PasswordSignInError) {
        switch error {
        case .totpRequired:
            step = .code
            code = ""
        case .invalidTotp:
            code = ""
            message = error.message
        case .invalidGrant:
            // During the code step this means the account got locked (or the password changed): start over.
            step = .credentials
            code = ""
            password = ""
            message = error.message
        case .instanceChanged:
            finished = true
        default:
            message = error.message
        }
    }

    private var trimmedLogin: String {
        login.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedCode: String {
        code.filter(\.isNumber)
    }
}
