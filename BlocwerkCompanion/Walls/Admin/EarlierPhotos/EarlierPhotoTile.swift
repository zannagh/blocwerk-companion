import SwiftUI

/// One earlier photo: a button while it can be removed, else the picture (or a grey one) with the reason.
struct EarlierPhotoTile: View {
    let wallId: UUID
    let photo: EarlierPhoto
    let ask: () -> Void

    var body: some View {
        if photo.canBeRemoved {
            Button(action: ask) { tile }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove: \(photo.position), until \(EarlierPhotoText.day(photo.until))")
        } else {
            tile.accessibilityElement(children: .combine)
        }
    }

    private var tile: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            // The picture lies on the grey tile, so its own width never pushes the next one aside.
            Rectangle()
                .fill(.bwBorder)
                .frame(height: 110)
                .overlay {
                    if photo.removedAt == nil {
                        WallPhoto(wallId: wallId, sha: photo.sha) { image in
                            Image(uiImage: image).resizable().scaledToFill()
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: BWRadius.small))
                .accessibilityHidden(true)
            Text(photo.position).bwFont(.secondary).foregroundStyle(.bwText)
            if let line {
                Text(line).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
        .multilineTextAlignment(.leading)
        .contentShape(.rect)
    }

    private var line: String? {
        if let removedAt = photo.removedAt {
            return "Removed on \(EarlierPhotoText.day(removedAt))" + (photo.removedBy.map { " by \($0)" } ?? "")
        }
        return photo.isTodays ? "Also on the wall today" : nil
    }
}
