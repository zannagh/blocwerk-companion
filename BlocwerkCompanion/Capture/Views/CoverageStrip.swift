import SwiftUI

/// The wall seen so far, flattened onto the wall's direction, so missed corners show without
/// walking back. The image is drawn off the main thread.
struct CoverageStrip: View {
    let image: StripImage?

    var body: some View {
        if let image, let picture = image.cgImage {
            Image(decorative: picture, scale: 1)
                .resizable()
                .interpolation(.none)
                .aspectRatio(contentMode: .fit)
                .accessibilityLabel("Coverage of the wall seen so far")
        } else {
            Color.clear
        }
    }
}
