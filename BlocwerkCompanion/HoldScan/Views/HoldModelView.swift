import RealityKit
import SwiftUI

/// The computed hold, to turn with a finger.
struct HoldModelView: View {
    let url: URL

    @State private var failed = false

    var body: some View {
        RealityView { content in
            guard let model = try? await Entity(contentsOf: url) else {
                failed = true
                return
            }
            // Holds differ in size: each fills the view the same.
            let bounds = model.visualBounds(relativeTo: nil)
            let largest = max(bounds.extents.x, bounds.extents.y, bounds.extents.z, 0.001)
            let holder = Entity()
            model.position = -bounds.center
            holder.addChild(model)
            holder.scale = SIMD3(repeating: 2 / largest)
            content.add(holder)
        }
        .realityViewCameraControls(.orbit)
        .frame(height: 320)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.md))
        .clipShape(.rect(cornerRadius: BWRadius.md))
        .overlay {
            if failed {
                Text("The model cannot be shown.").bwFont(.secondary)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Model of the hold")
        // A model computed again is another file with the same name.
        .id(modified)
    }

    private var modified: Date? {
        try? URL(filePath: url.path).resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }
}
