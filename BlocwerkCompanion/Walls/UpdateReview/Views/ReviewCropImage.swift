import SwiftUI
import UIKit

/// One crop of the update (`/api/refreshes/{r}/review/{key}/{view}` or a look-over finding's picture), read with the
/// device key. A picture the instance has no answer for is left out, as the web hides a broken image.
struct ReviewCropImage: View {
    let path: String
    let client: APIClient?
    let caption: String
    /// A small square without its caption, for a line of a list.
    var isThumbnail = false
    var thumbnailSide: CGFloat = 54

    @State private var image: UIImage?
    @State private var failed = false
    /// A thumbnail is read once it has been scrolled into view: a long list would ask for all of them at once.
    @State private var wasSeen = false

    var body: some View {
        if !failed {
            Group {
                if isThumbnail {
                    thumbnail
                } else {
                    captioned
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(caption)
            .onScrollVisibilityChange(threshold: 0.01) { wasSeen = wasSeen || $0 }
            .task(id: isWanted ? path : nil) {
                if isWanted {
                    await load()
                }
            }
        }
    }

    private var isWanted: Bool {
        !isThumbnail || wasSeen
    }

    private var captioned: some View {
        VStack(spacing: BWSpace.xs) {
            Group {
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                } else {
                    Color.bwBgSurfaceAlt.overlay { ProgressView() }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 120, maxHeight: 220)
            .clipShape(.rect(cornerRadius: BWRadius.md))
            Text(caption).bwFont(.caption).foregroundStyle(.bwTextSecondary)
        }
    }

    private var thumbnail: some View {
        Color.bwBgSurfaceAlt
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                }
            }
            .frame(width: thumbnailSide, height: thumbnailSide)
            .clipShape(.rect(cornerRadius: BWRadius.md))
    }

    private func load() async {
        guard let client else {
            failed = true
            return
        }
        guard let data = try? await client.send(path, method: "GET"), let loaded = await UIImage(data: data)?.byPreparingForDisplay() else {
            failed = !Task.isCancelled
            return
        }
        image = loaded
    }
}
