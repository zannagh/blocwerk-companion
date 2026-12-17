import Foundation

/// The agreement to the community rules (`POST /api/v1/me/terms`) of the account signed in here.
extension AuthStore {
    /// The signed-in account has not agreed.
    var mustAgreeToTerms: Bool {
        TermsGate.holdsBackWrites(state)
    }

    /// Shows the sheet for an account that has to agree, and drops it (and the last failure) when nobody has to: another
    /// account, an agreed one, signed out. Called whenever `TermsGate.accountToAsk` changes.
    func syncTermsPrompt() {
        termsFailure = nil
        showsTerms = mustAgreeToTerms
    }

    /// The instance refused a write for the rules (`terms-not-accepted`) while the app still thought the account was
    /// free to write (an offline launch, an older answer): the instance is right, so hold writes back and show the sheet. An
    /// account not read yet changes nothing here: the sheet comes when it is, and the write waits in its queue.
    /// Only for the account and instance that wrote the refused write: `owner` and `partition` are theirs (nil: unknown,
    /// which for the owner means an old write nobody can vouch for, so nothing happens; `anyOwner`: an upload).
    func requireTerms(owner: UUID?, partition: String?, anyOwner: Bool = false) async {
        guard case .signedIn(var current?) = state, anyOwner || owner == current.id,
              partition == nil || partition == instance.map(WallCaches.partition(for:)) else {
            return
        }
        if current.terms != .pending {
            current.terms = .pending
            state = .signedIn(current)
        }
        await reopenTerms()
    }

    /// Brings the sheet back from a held-back control. Off, then on again: a presentation SwiftUI dropped leaves the flag
    /// true, and setting true over true would do nothing.
    func reopenTerms() async {
        showsTerms = false
        await Task.yield()
        showsTerms = true
    }

    /// Records the agreement for the account that is signed in now. The answer counts only for the account, key and
    /// instance it was asked for; one that arrives after a switch changes nothing. A failure keeps the account unagreed,
    /// says why in `termsFailure` and leaves the sheet up (or lets a tap on a held-back control open it again).
    func agreeToTerms() async {
        guard let account = TermsGate.accountToAsk(state), let asked = key, let client, let askedInstance = instance,
              !isAgreeing else {
            return
        }
        isAgreeing = true
        defer { isAgreeing = false }
        termsFailure = nil
        do {
            try await client.acceptTerms()
        } catch {
            if TermsGate.accountToAsk(state) == account, key == asked {
                termsFailure = Self.termsMessage(for: error)
            }
            return
        }
        guard instance == askedInstance, key == asked, case .signedIn(var current?) = state, current.id == account else {
            return
        }
        current.terms = .agreed(ISO8601DateFormatter().string(from: .now))
        state = .signedIn(current)
        showsTerms = false
        NotificationCenter.default.post(name: .termsAgreed, object: nil)
    }

    private static func termsMessage(for error: any Error) -> String {
        switch error {
        case APIError.rateLimited: "Too many tries. Try again later."
        case APIError.status(403): "This device cannot agree for the account."
        case APIError.status, APIError.unauthorized: "The instance did not take it. Try again later."
        default: "This needs a connection to the instance. Try again when you are online."
        }
    }
}
