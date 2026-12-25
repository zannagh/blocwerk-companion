import SwiftUI

/// "Remove this photo?": the photo, what the removal does and, when it is so, that it ends the undo of the last update.
struct EarlierPhotoQuestion: View {
    let wallId: UUID
    let photo: EarlierPhoto
    let model: EarlierPhotosModel
    /// What the page it was opened from calls the photo; nil: its place and its last day.
    var title: String?
    let remove: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                Text("Remove this photo?")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                WallPhoto(wallId: wallId, sha: photo.sha, widths: WallPhotoWidths.panel) { image in
                    Image(uiImage: image).resizable().scaledToFit()
                }
                .frame(maxWidth: .infinity, minHeight: 120, maxHeight: 320)
                .accessibilityLabel("The photo to remove")
                Text(title ?? "\(photo.position), until \(EarlierPhotoText.day(photo.until))")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                ForEach(EarlierPhotoText.facts, id: \.self) { fact in
                    HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                        Text("•").accessibilityHidden(true)
                        Text(fact)
                    }
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                }
                if let until = photo.endsUndoOf {
                    BWNotice(text: EarlierPhotoText.endsUndo(until: until), kind: .warning)
                }
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: BWSpace.m) { buttons }
                    VStack(alignment: .leading, spacing: BWSpace.m) { buttons }
                }
                .disabled(model.isRemoving)
            }
            .padding(BWSpace.xxxl)
        }
        .presentationBackground(.bwBgSurface)
        .presentationDetents([.large])
        .interactiveDismissDisabled(model.isRemoving)
        .onChange(of: model.failure) { _, failure in
            if let failure {
                AccessibilityNotification.Announcement(failure).post()
            }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button("Cancel") { model.dismiss() }
            .buttonStyle(BWSecondaryButtonStyle())
        Button(model.isRemoving ? "Removing…" : "Remove photo", role: .destructive, action: remove)
            .buttonStyle(BWDangerButtonStyle())
    }
}
