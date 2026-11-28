import Foundation

enum AuthState: Equatable {
    case signedOut
    /// The match code is shown; the browser has not opened yet.
    case confirming
    /// The browser sheet is open, or the code is being traded for a key.
    case signingIn
    /// A key is stored. The account is nil until the instance has answered.
    case signedIn(Account?)

    var isSignedIn: Bool {
        if case .signedIn = self {
            return true
        }
        return false
    }
}
