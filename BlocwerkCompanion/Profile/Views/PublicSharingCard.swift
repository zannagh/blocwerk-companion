import SwiftUI

/// "Allow sharing my info on public walls", off until the person turns it on. The explanation is the web account page's.
struct PublicSharingCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    /// The web account page's words for this setting.
    static let explanation =
        "Off: visitors of a public wall who are not members see you under a made-up name, without your picture and "
        + "without your videos. On: they see your name, your profile picture, the videos you uploaded and your "
        + "place on the leaderboard. Members of your walls see you as before either way."

    var body: some View {
        BWCard(title: "Public walls") {
            Toggle("Allow sharing my info on public walls", isOn: Binding(
                get: { profile.sharesInfoOnPublicWalls ?? false },
                set: { shares in Task { await model.setSharesInfoOnPublicWalls(shares) } }))
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .tint(.bwAccent)
            Text(Self.explanation)
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            FieldError(text: model.errors[.publicSharing])
        }
    }
}
