import SwiftUI

/// The one-time offer right after a fresh web sign-in: "Link your Apple ID?" with Link Apple ID and Not now. The
/// instance's own sentence shows if it refuses.
struct AppleLinkOfferModifier: ViewModifier {
    @Environment(AuthStore.self) private var auth
    @Environment(InstanceStore.self) private var instances
    @State private var isOffering = false
    @State private var isLinking = false
    @State private var outcome: String?

    func body(content: Content) -> some View {
        content
            .onChange(of: auth.offersAppleLink) { _, offers in
                if offers {
                    auth.appleOfferIsOpen = true
                    Task { await check() }
                }
            }
            .onChange(of: AppleLinkOffer.isOpen(asking: isOffering, linking: isLinking, outcome: outcome)) { _, open in
                if !open {
                    auth.appleOfferIsOpen = false
                }
            }
            .alert(AppleLinkOffer.title, isPresented: $isOffering) {
                Button("Link Apple ID") { Task { await link() } }
                Button("Not now", role: .cancel) {}
            } message: {
                Text(AppleLinkOffer.message)
            }
            .alert(
                "Apple ID", isPresented: Binding(get: { outcome != nil }, set: { if !$0 { outcome = nil } })
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(outcome ?? "")
            }
    }

    private func check() async {
        auth.offersAppleLink = false
        guard let service = ProfileServices.current(instances: instances), let profile = try? await service.profile() else {
            auth.appleOfferIsOpen = false
            return
        }
        isOffering = AppleLinkOffer.shouldOffer(profile)
        auth.appleOfferIsOpen = isOffering
    }

    private func link() async {
        guard let service = ProfileServices.current(instances: instances) else {
            return
        }
        isLinking = true
        defer { isLinking = false }
        do {
            try await AppleLinker.link(service: service, authorizer: auth.appleAuthorizer)
            outcome = "Your Apple ID is linked."
        } catch let error as AppleSignInError {
            outcome = error.message
        } catch {
            outcome = "Could not link your Apple ID. Check your connection and try again."
        }
    }
}

extension View {
    func offersAppleLink() -> some View {
        modifier(AppleLinkOfferModifier())
    }
}
