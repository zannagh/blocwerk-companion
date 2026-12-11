import SwiftUI

/// One item on the deck: the question with the boulders on the hold, the old and new pictures side by side (a tap shows
/// them large), what happens when it is left alone, and the answers as big buttons, the suggested one marked.
struct ReviewItemCard: View {
    let item: ReviewItem
    let runId: UUID
    let client: APIClient?
    let canSkip: Bool
    let answer: (ReviewAnswer) -> Void
    let skip: () -> Void

    @State private var zoomed = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(ReviewCopy.question(item)).bwFont(.button).foregroundStyle(.bwTextHeading)
            ForEach([ReviewCopy.skipLine(item), ReviewCopy.usedBy(item.boulders)].compactMap(\.self), id: \.self) { line in
                Text(line).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Button { zoomed = true } label: { pictures }
                .buttonStyle(.plain)
                .accessibilityHint("Shows the pictures larger")
            Text(ReviewCopy.detail(item)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            ForEach(item.buttons, id: \.self) { given in
                if given == item.suggested {
                    Button(ReviewCopy.answer(item, given)) { answer(given) }
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                        .accessibilityHint("Suggested: what Apply does when nobody answers")
                } else {
                    Button(ReviewCopy.answer(item, given)) { answer(given) }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
            if canSkip {
                Button("Skip for now", action: skip)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .bwCard()
        .sheet(isPresented: $zoomed) { zoom }
    }

    private var pictures: some View {
        HStack(alignment: .top, spacing: BWSpace.s) {
            ForEach(ReviewPicture.of(item)) { picture in
                if picture.isPending {
                    Text(ReviewPicture.pendingText)
                        .bwFont(.small).foregroundStyle(.bwTextSecondary)
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.md))
                } else {
                    ReviewCropImage(path: path(picture), client: client, caption: picture.caption)
                }
            }
        }
    }

    private var zoom: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: BWSpace.l) {
                    ForEach(ReviewPicture.of(item).filter { !$0.isPending }) { picture in
                        ReviewCropImage(path: path(picture), client: client, caption: picture.caption)
                    }
                }
                .padding(BWSpace.l)
            }
            .navigationTitle(ReviewCopy.group(item.group))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { zoomed = false } }
            }
        }
    }

    private func path(_ picture: ReviewPicture) -> String {
        APIClient.reviewCropPath(runId, key: item.key, view: picture.view)
    }
}
