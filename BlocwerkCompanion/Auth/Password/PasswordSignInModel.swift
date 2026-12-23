import Foundation
import Observation

/// The "Sign in with username" sheet: the username (or e-mail) and password, then the code when the instance asks for
/// one: the authenticator's, or a recovery code. The password lives only here, and only until the sheet closes.
@MainActor
@Observable
final class PasswordSignInModel: Identifiable {
    enum Step: Equatable {
        case credentials
        case code
        /// Instead of `code`, for somebody without the authenticator.
        case recoveryCode
        /// The last recovery code was entered: it signs in only in the browser.
        case browser
    }

    static let wrongRecoveryCode = "That code did not work. Each recovery code works only once: try another one. After 5 wrong tries, signing in is paused for 15 minutes."

    var login = ""
    var password = ""
    var code = ""
    private(set) var step = Step.credentials
    private(set) var message: String?
    private(set) var isWorking = false
    /// Signed in: the sheet closes.
    private(set) var finished = false

    init(login: String = "", password: String = "", step: Step = .credentials, message: String? = nil) {
        self.login = login
        self.password = password
        self.step = step
        self.message = message
    }

    var canSubmit: Bool {
        guard !isWorking, !trimmedLogin.isEmpty, !password.isEmpty else {
            return false
        }
        return switch step {
        case .credentials: true
        case .code: trimmedCode.count == 6
        case .recoveryCode: !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .browser: false
        }
    }

    func submit(with auth: AuthStore) async {
        guard canSubmit else {
            return
        }
        message = nil
        let sent: String?
        switch step {
        case .code:
            sent = trimmedCode
        case .recoveryCode:
            // What cannot be a code is not sent: the tries are few.
            guard let read = RecoveryCode.read(code) else {
                message = RecoveryCode.sentence
                return
            }
            sent = read
        case .credentials, .browser:
            sent = nil
        }
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.signInWithPassword(login: trimmedLogin, password: password, totpCode: sent)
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

    /// Between the authenticator's code and a recovery code.
    func switchCode() {
        step = step == .recoveryCode ? .code : .recoveryCode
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
            message = step == .recoveryCode
                ? Self.wrongRecoveryCode
                : error.message
        case .lastRecoveryCode:
            step = .browser
            code = ""
            password = ""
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
