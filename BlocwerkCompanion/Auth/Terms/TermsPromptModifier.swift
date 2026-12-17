import SwiftUI

/// Shows `TermsSheet` for a signed-in account that has not agreed, and again for the next account that has not.
struct TermsPromptModifier: ViewModifier {
    @Environment(AuthStore.self) private var auth

    func body(content: Content) -> some View {
        @Bindable var auth = auth
        content
            .onChange(of: TermsGate.accountToAsk(auth.state), initial: true) {
                auth.syncTermsPrompt()
            }
            .sheet(isPresented: $auth.showsTerms) {
                TermsSheet()
            }
    }
}

extension View {
    func asksForTerms() -> some View {
        modifier(TermsPromptModifier())
    }
}
