import SwiftUI

/// Settings > Blocwerk instances: the list, which one is active, and adding an address. The app starts on blocwerk.app
/// without asking; self-hosters add their own here. A link opens in the app only for an instance on this list.
struct InstancesCard: View {
    static let defaultHint =
        "The app started on blocwerk.app. Running your own Blocwerk? Add its address here. Links to it open in the app once it is on this list."

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var address = ""
    @State private var isAdding = false
    @State private var removing: URL?

    var body: some View {
        BWCard(title: "Blocwerk instances") {
            if instances.isDefaultChoice {
                Text(Self.defaultHint)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            ForEach(instances.instances, id: \.self) { instance in
                InstanceRow(
                    instance: instance,
                    isActive: instance == instances.active,
                    isSignedIn: isSignedIn(instance),
                    isPreset: instances.isPreset(instance),
                    activate: { Task { await instances.activate(instance) } },
                    remove: { removing = instance })
            }
            if isAdding {
                InstanceAddressSection(address: $address)
                Button("Add and switch", action: add)
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(InstanceURL.parse(address) == nil)
            } else {
                Button("Add a custom address", systemImage: "plus") {
                    address = ""
                    isAdding = true
                }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
        .confirmsUnsentWrites(signingOutOf: $removing) { instance in
            Task { await instances.remove(instance) }
        }
    }

    /// Read from the key store; the view redraws whenever the active instance's state changes.
    private func isSignedIn(_ instance: URL) -> Bool {
        if instance == instances.active {
            return auth.state.isSignedIn
        }
        return auth.credentials.hasKey(for: instance)
    }

    private func add() {
        Task {
            if await instances.add(address) != nil {
                isAdding = false
            }
        }
    }
}
