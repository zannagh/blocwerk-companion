import SwiftUI

/// Settings: "Lock with Face ID, Touch ID or passcode". One line says what it does.
struct FaceIDCard: View {
    @Environment(AppSettings.self) private var settings
    @Environment(InstanceStore.self) private var instances
    @Environment(AppLock.self) private var lock
    @State private var model: FaceIDSwitch?

    var body: some View {
        BWCard(title: "Lock") {
            Toggle("Lock with Face ID, Touch ID or passcode", isOn: Binding(
                get: { settings.usesFaceID },
                set: { on in Task { await switchModel.setEnabled(on) } }))
                .tint(.bwAccent)
                .bwFont(.body)
                .foregroundStyle(.bwText)
                .disabled(switchModel.isWorking)
            Text("Asks for Face ID, Touch ID or your passcode when Blocwerk opens and keeps this device's key behind it.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            FieldError(text: switchModel.message)
        }
    }

    private var switchModel: FaceIDSwitch {
        if let model {
            return model
        }
        let created = FaceIDSwitch(
            settings: settings, credentials: instances.auth.credentials, lock: lock,
            authenticator: lock.authenticator, instances: { instances.instances })
        DispatchQueue.main.async { model = created }
        return created
    }
}
