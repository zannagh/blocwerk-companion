import Foundation

extension DebugLaunch {
    /// `-bwPasswordSignIn credentials|code|recovery|wrong|last|error` opens the "Sign in with username" sheet on the
    /// signed-out Profile, on its first step, on a code step, after a wrong or the last recovery code, or with a refusal, for
    /// screenshots.
    @MainActor
    static var passwordSignIn: PasswordSignInModel? {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "bwPasswordSignIn") {
        case "credentials": PasswordSignInModel(login: "Blocwerk-Tester")
        case "code": PasswordSignInModel(login: "Blocwerk-Tester", step: .code)
        case "recovery": PasswordSignInModel(login: "Blocwerk-Tester", step: .recoveryCode)
        case "wrong":
            PasswordSignInModel(login: "Blocwerk-Tester", password: "x", step: .recoveryCode, message: PasswordSignInModel.wrongRecoveryCode)
        case "last":
            PasswordSignInModel(login: "Blocwerk-Tester", step: .browser, message: PasswordSignInError.lastRecoveryCode(nil).message)
        case "error": PasswordSignInModel(login: "Blocwerk-Tester", message: PasswordSignInError.invalidGrant.message)
        default: nil
        }
        #else
        nil
        #endif
    }
}
