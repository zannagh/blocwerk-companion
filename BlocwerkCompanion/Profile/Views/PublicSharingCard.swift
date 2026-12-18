import SwiftUI

/// "Allow sharing my info on public walls", off until the person turns it on. The words are the server's meaning: off,
/// visitors who are not members of a wall never see the person's name, picture or videos.
struct PublicSharingCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    var body: some View {
        BWCard(title: "Public walls") {
            Toggle("Allow sharing my info on public walls", isOn: Binding(
                get: { profile.sharesInfoOnPublicWalls ?? false },
                set: { shares in Task { await model.setSharesInfoOnPublicWalls(shares) } }))
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .tint(.bwAccent)
            Text("Off, people who visit a public wall without being a member never see your name, picture or videos.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            FieldError(text: model.errors[.publicSharing])
        }
    }
}
