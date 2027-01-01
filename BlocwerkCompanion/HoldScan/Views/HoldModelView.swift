import RealityKit
import SwiftUI

/// The computed hold, to turn with a finger.
struct HoldModelView: View {
    let url: URL
    var height: CGFloat = 320
    /// For a view over another one of these, which gets none of the default light and would draw black.
    var bringsLight = false

    @State private var failed = false
    /// The file, by name and date, that is on screen: a large model takes seconds, and the box would be empty.
    @State private var shown: String?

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
            if bringsLight {
                let light = DirectionalLight()
                light.light.intensity = 3000
                light.look(at: .zero, from: [1, 1.5, 3], relativeTo: nil)
                content.add(light)
            }
            shown = version
        }
        .realityViewCameraControls(.orbit)
        .frame(height: height)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.md))
        .clipShape(.rect(cornerRadius: BWRadius.md))
        .overlay {
            if failed {
                Text("The model cannot be shown.").bwFont(.secondary)
            } else if isLoading {
                ProgressView()
            }
        }
        .accessibilityElement()
        .accessibilityLabel(isLoading ? "Loading the model of the hold" : "Model of the hold")
        // A model computed again is another file with the same name.
        .id(version)
    }

    private var isLoading: Bool {
        !failed && shown != version
    }

    private var version: String {
        let date = try? URL(filePath: url.path).resourceValues(forKeys: [.contentModificationDateKey])
            .contentModificationDate
        return "\(url.lastPathComponent) \(date?.timeIntervalSince1970 ?? 0)"
    }
}
