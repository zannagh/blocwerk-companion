import SwiftUI

/// Settings > Blocwerk instances: the list, which one is active, and adding an address.
struct InstancesCard: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var address = ""
    @State private var isAdding = false

    var body: some View {
        BWCard(title: "Blocwerk instances") {
            ForEach(instances.instances, id: \.self) { instance in
                InstanceRow(
                    instance: instance,
                    isActive: instance == instances.active,
                    isSignedIn: isSignedIn(instance),
                    isPreset: instances.isPreset(instance),
                    activate: { Task { await instances.activate(instance) } },
                    remove: { Task { await instances.remove(instance) } })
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
    }

    /// Read from the key store; the view redraws whenever the active instance's state changes.
    private func isSignedIn(_ instance: URL) -> Bool {
        if instance == instances.active {
            return auth.state.isSignedIn
        }
        return (try? auth.credentials.key(for: instance)) != nil
    }

    private func add() {
        Task {
            if await instances.add(address) != nil {
                isAdding = false
            }
        }
    }
}
