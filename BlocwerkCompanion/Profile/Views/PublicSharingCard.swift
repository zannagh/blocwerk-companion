import SwiftUI

/// "Allow sharing my info on public walls", off until the person turns it on.
struct PublicSharingCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    /// What the setting changes for a visitor of a public wall who is not a member, as the server does it.
    static let explanation =
        "Off: visitors of a public wall who are not members see you under a made-up name that changes with every "
        + "visit, with a blurred version of your picture, and without your videos or the text of your comments. Boulders "
        + "you set are credited to \"a setter\". Where a wall shows its leaderboard, your scores on it stay visible under that name. "
        + "On: they see your name, your profile picture, the videos you uploaded, your comments, your name on boulders "
        + "you set and, where the wall shows its leaderboard, your place on it. Members of your walls see you as before "
        + "either way."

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
