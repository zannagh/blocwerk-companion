import SwiftUI
import UIKit

/// Notifications on this iPhone: turn them on (iOS asks), send to iOS Settings when they were refused there, or switch
/// them off here only (the token is removed from every instance it went to).
struct PushDeviceRow: View {
    @Environment(InstanceStore.self) private var instances
    @State private var push = PushCenter.shared

    var body: some View {
        Group {
            switch push.authorization {
            case .denied:
                VStack(alignment: .leading, spacing: BWSpace.s) {
                    Text("Notifications for Blocwerk are off in iOS Settings.")
                        .bwFont(.secondary)
                        .foregroundStyle(.bwText)
                    Button("Open iOS Settings", action: openSettings)
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            case .notDetermined:
                Button("Turn on notifications on this iPhone") {
                    Task { await push.requestPermission() }
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
            default:
                Toggle("On this iPhone", isOn: Binding(get: { !push.isOffOnThisDevice }, set: setOn))
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                    .tint(.bwAccent)
            }
        }
        .task { await push.refresh() }
    }

    private func setOn(_ on: Bool) {
        push.isOffOnThisDevice = !on
        guard !on else {
            return
        }
        Task { await push.switchOff(instances: instances.instances, auth: instances.auth) }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
