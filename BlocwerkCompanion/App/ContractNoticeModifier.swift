import SwiftUI

/// Checks the active instance's version at launch, on a switch, on return to the app and after a refusal, and shows
/// "update required" or "this server is older than your app".
struct ContractNoticeModifier: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(AppLinkModel.self) private var links
    @Environment(ContractNoticeModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        // Read here, not only in the binding, so a closing link sheet or offer re-evaluates the body.
        let presentable = mayPresent
        return content
            .task(id: instances.active) { await model.refresh(instances.active) }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    refresh()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .clientUpdateRequired).receive(on: RunLoop.main)) { _ in
                refresh()
            }
            .sheet(isPresented: shows(.updateRequired, presentable)) {
                UpdateRequiredView { model.dismiss() }
            }
            .alert("This server is older than your app", isPresented: shows(.serverOlder, presentable)) {
                Button("OK") { model.dismiss() }
            } message: {
                Text("Some things may not work until the server is updated.")
            }
    }

    private func refresh() {
        Task { await model.refresh(instances.active) }
    }

    /// As the rules sheet: not while the app presents something else on its own account.
    private var mayPresent: Bool {
        TermsGate.mayPresent(
            linkIsOpen: links.visit != nil || links.webPage != nil, appleOfferIsOpen: auth.appleOfferIsOpen || auth.offersAppleLink)
    }

    private func shows(_ standing: ContractStanding, _ presentable: Bool) -> Binding<Bool> {
        Binding(
            get: { presentable && model.notice == standing },
            // Closed by the reader; a sheet taken away because something else opened stays untold.
            set: { if !$0, mayPresent { model.dismiss() } })
    }
}
