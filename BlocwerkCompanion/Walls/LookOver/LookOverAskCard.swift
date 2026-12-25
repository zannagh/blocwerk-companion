import SwiftUI

/// Asked before "It is this hold" or "It is here": the hold before the update beside what was tapped, what the answer
/// does, and the two buttons, which stay in reach however large the text is.
struct LookOverAskCard: View {
    let finding: LookOverFinding
    let place: LookOverPlace
    let cut: UIImage
    let wallId: UUID
    let client: APIClient?
    let isEnabled: Bool
    let cancel: () -> Void
    let confirm: () -> Void

    var body: some View {
        VStack(spacing: BWSpace.l) {
            LookOverHuggingScroll {
                VStack(alignment: .leading, spacing: BWSpace.m) {
                    pictures
                    Text(LookOverCardCopy.placeQuestion(finding, place)).bwFont(.body).foregroundStyle(.bwText)
                    Text(LookOverCardCopy.placeNote(place)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            AdaptiveRow {
                Button("Cancel", action: cancel)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                Button(LookOverCardCopy.placeConfirm(place), action: confirm)
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(!isEnabled)
            }
        }
        .padding(BWSpace.xl)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: BWRadius.lg, topTrailingRadius: BWRadius.lg)
                .fill(.bwBgSurface)
                .shadow(color: .black.opacity(0.2), radius: 12, y: -2)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var pictures: some View {
        AdaptiveRow {
            if finding.details.hasOld {
                ReviewCropImage(
                    path: APIClient.lookOverPicturePath(wallId, findingId: finding.id, view: .old), client: client,
                    caption: "Before the update")
            }
            VStack(spacing: BWSpace.xs) {
                Image(uiImage: cut).resizable().scaledToFit()
                    .clipShape(.rect(cornerRadius: BWRadius.md))
                    .frame(maxWidth: .infinity, minHeight: 120, maxHeight: 220)
                Text("You tapped").bwFont(.caption).foregroundStyle(.bwTextSecondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("You tapped")
        }
    }
}
