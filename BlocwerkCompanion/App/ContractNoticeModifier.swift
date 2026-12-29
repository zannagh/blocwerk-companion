import SwiftUI

/// Checks the active instance's version at launch, on a switch, on return to the app and after a refusal, and shows
/// "update required" or "this server is older than your app".
struct ContractNoticeModifier: ViewModifier {
    @Environment(InstanceStore.self) private var instances
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = ContractNoticeModel()

    func body(content: Content) -> some View {
        content
            .task(id: instances.active) { await model.refresh(instances.active) }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    refresh()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .clientUpdateRequired).receive(on: RunLoop.main)) { _ in
                refresh()
            }
            .sheet(isPresented: shows(.updateRequired)) {
                UpdateRequiredView { model.dismiss() }
            }
            .alert("This server is older than your app", isPresented: shows(.serverOlder)) {
                Button("OK") { model.dismiss() }
            } message: {
                Text("Some things may not work until the server is updated.")
            }
    }

    private func refresh() {
        Task { await model.refresh(instances.active) }
    }

    private func shows(_ standing: ContractStanding) -> Binding<Bool> {
        Binding(get: { model.notice == standing }, set: { if !$0 { model.dismiss() } })
    }
}
