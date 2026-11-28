import SwiftUI
import UIKit

/// A wall photo from the image cache: the first of `widths` that loads, a quiet placeholder while it loads and
/// "No Photo" without one.
struct WallPhoto<Content: View>: View {
    let wallId: UUID
    let sha: String?
    var widths: [Int] = WallPhotoWidths.card
    @ViewBuilder var content: (UIImage) -> Content

    @Environment(\.wallDataSource) private var source
    @State private var loaded: (sha: String, image: UIImage)?
    @State private var failed = false

    var body: some View {
        Group {
            // A sharper rendition replaces the shown one only once it has loaded.
            if let loaded, loaded.sha == sha {
                content(loaded.image)
            } else if failed || !WallPaths.isSha(sha) {
                Text("No Photo")
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.bwBgSurfaceAlt)
            } else {
                Rectangle().fill(.bwBgSurfaceAlt)
            }
        }
        .task(id: "\(sha ?? "")\(widths)") {
            failed = false
            guard let sha, let source, WallPaths.isSha(sha) else {
                return
            }
            if let found = await WallImageCache.shared.image(
                wallId: wallId, sha: sha, widths: widths, source: source) {
                loaded = (sha, found.image)
            } else {
                failed = true
            }
        }
    }
}
