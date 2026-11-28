import SwiftUI

/// The per-type notification opt-outs under a disclosure, with the web's wording. A checked row is a type you receive.
struct NotificationsCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    @State private var isExpanded = DebugLaunch.expandsNotifications

    var body: some View {
        DisclosureGroup("Notifications", isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("These apply once notifications are enabled on this device. Turn a type off to stop being notified about it.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                ForEach(NotificationOption.allCases) { option in
                    Toggle(option.title, isOn: Binding(
                        get: { profile.receives(option) },
                        set: { enabled in Task { await model.setNotification(option, enabled: enabled) } }))
                        .bwFont(.secondary)
                        .foregroundStyle(.bwText)
                        .tint(.bwAccent)
                }
                FieldError(text: model.errors[.notifications])
            }
            .padding(.top, BWSpace.m)
        }
        .bwFont(.sectionTitle)
        .foregroundStyle(.bwTextHeading)
        .tint(.bwTextSecondary)
        .bwCard()
    }
}
