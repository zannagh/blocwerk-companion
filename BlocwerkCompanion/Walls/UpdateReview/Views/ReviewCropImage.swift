import SwiftUI
import UIKit

/// One crop of the update (`/api/refreshes/{r}/review/{key}/{view}` or a look-over finding's picture), read with the
/// device key. A picture the instance has no answer for is left out, as the web hides a broken image.
struct ReviewCropImage: View {
    let path: String
    let client: APIClient?
    let caption: String

    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        if !failed {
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
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(caption)
            .task(id: path) { await load() }
        }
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
