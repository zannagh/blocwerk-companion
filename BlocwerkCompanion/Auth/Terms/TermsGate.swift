import Foundation

/// When the app asks for the agreement to the community rules, and what it holds back until then: the moderation-relevant
/// writes (comments, beta videos). Reading stays open. Only an account the instance said has not agreed is held back.
enum TermsGate {
    /// The account that has to agree before it writes, or nil.
    static func accountToAsk(_ state: AuthState) -> UUID? {
        if case .signedIn(let account?) = state, account.terms == .pending {
            return account.id
        }
        return nil
    }

    static func holdsBackWrites(_ state: AuthState) -> Bool {
        accountToAsk(state) != nil
    }
}
