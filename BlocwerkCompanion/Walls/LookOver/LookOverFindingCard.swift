import SwiftUI

/// One finding on the look-over deck: what it is about, the boulders on the hold, its content, and Skip.
struct LookOverFindingCard: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?
    let canSkip: Bool
    let webURL: URL?
    let isPending: Bool
    let answer: (LookOverAnswerKind, [UUID]?) -> Void
    let skip: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(LookOverCardCopy.heading(finding)).bwFont(.button).foregroundStyle(.bwTextHeading)
            Text(LookOverCardCopy.boulderLine(finding)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            LookOverFindingContent(
                finding: finding, wallId: wallId, client: client, webURL: webURL, isPending: isPending, answer: answer)
            if canSkip {
                Button("Skip for now", action: skip)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .bwCard()
    }
}
