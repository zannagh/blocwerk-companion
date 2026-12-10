import Foundation

extension AuthStore {
    /// A key that goes or changes takes the account a background Health check uses for `instance` with it.
    func forgetBackgroundAccount(on instance: URL) {
        HealthBackgroundAccount.forget(on: instance, defaults: backgroundAccounts)
    }
}
