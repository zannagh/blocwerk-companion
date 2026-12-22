import SwiftUI

/// "Allow sharing my info on public walls", off until the person turns it on.
struct PublicSharingCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    /// What the setting changes for a visitor of a public wall who is not a member, as the server does it from 1.7.0 on.
    /// The website's account page and the privacy page say the same; keep the three alike.
    static let explanation = [off, on, before].joined(separator: "\n\n")

    private static let off =
        "Off: visitors of a public wall who are not members see what you set and climbed, and can read the comments you "
        + "write after you have closed our notice on the website that a wall of yours is public, but under a made-up name "
        + "that changes with every visit. Links and names are taken out of your comments where we recognise them. Your "
        + "picture and your videos are not shown, and in this app not the text of your comments either. Where a wall "
        + "shows its leaderboard, your scores on it stay visible under the made-up name."

    private static let on =
        "On: they see your name, your profile picture, the videos you uploaded, your comments (also old ones, and those "
        + "you wrote before the wall was public), what you set and climbed and, where the wall shows its leaderboard, "
        + "your place on it. Members of your walls see you as before either way."

    private static let before =
        "Before you switch it on: visitors then know which comments and climbs are yours. If you switch it off again, you "
        + "do not get a made-up name back. Visitors then see none of your comments, nothing you did and no scores of "
        + "yours, and \"a setter\" on your boulders."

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
