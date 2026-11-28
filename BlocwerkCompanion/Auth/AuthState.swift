import Foundation

enum AuthState: Equatable {
    case signedOut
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
