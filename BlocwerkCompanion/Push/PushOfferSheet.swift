import SwiftUI

/// The app's own question before iOS's: what notifications are for, "Turn on" (then iOS asks) or "Not now".
struct PushOfferSheet: View {
    let push: PushCenter

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Get notified")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
            Text(
                "Hear when someone comments on or sends a boulder you set, when a wall update is ready to review, and when your 3D work is done. Choose which under Profile, Notifications."
            )
            .bwFont(.secondary)
            .foregroundStyle(.bwText)
            Spacer(minLength: 0)
            Button("Turn on") {
                Task { await push.requestPermission() }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            Button("Not now") {
                push.declineOffer()
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        .padding(BWSpace.xxl)
        .interactiveDismissDisabled()
    }
}
