import SwiftUI

/// Shows `TermsSheet` for a signed-in account that has not agreed, and again for the next account that has not. It
/// waits while a link's sheet or the Apple ID offer is up (`TermsGate.mayPresent`), then shows.
struct TermsPromptModifier: ViewModifier {
    @Environment(AuthStore.self) private var auth
    @Environment(AppLinkModel.self) private var links
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?

    func body(content: Content) -> some View {
        // Read here, not only in the binding, so a closing link sheet or offer re-evaluates the body.
        let presentable = mayPresent
        return content
            .onChange(of: TermsGate.accountToAsk(auth.state), initial: true) {
                auth.syncTermsPrompt()
            }
            .sheet(isPresented: Binding(
                get: { auth.showsTerms && presentable },
                set: { auth.showsTerms = $0 }
            )) {
                TermsSheet()
            }
    }

    private var mayPresent: Bool {
        TermsGate.mayPresent(
            linkIsOpen: links.visit != nil || links.webPage != nil, appleOfferIsOpen: auth.appleOfferIsOpen || auth.offersAppleLink,
            updateIsDue: contract?.notice == .updateRequired)
    }
}

extension View {
    func asksForTerms() -> some View {
        modifier(TermsPromptModifier())
    }
}
