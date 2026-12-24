import SwiftUI

/// One picture of a re-detect card: a square part of the panel photo with its outlines. A hold that would go is dashed.
struct RedetectPicture: View {
    /// Nil while it loads.
    let photo: UIImage?
    let frame: CGRect
    let outlines: [RedetectOutline]
    let caption: String

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            Canvas { context, size in
                guard let photo else {
                    return
                }
                // The whole photo, laid out so that the frame fills the picture.
                let whole = CGSize(width: size.width / frame.width, height: size.height / frame.height)
                context.translateBy(x: -frame.minX * whole.width, y: -frame.minY * whole.height)
                context.draw(Image(uiImage: photo), in: CGRect(origin: .zero, size: whole))
                for outline in outlines {
                    let path = outline.path(in: whole)
                    context.stroke(path, with: .color(.black), lineWidth: 0.022 * size.width)
                    context.stroke(path, with: .color(outline.role.color), style: StrokeStyle(
                        lineWidth: 0.012 * size.width, dash: outline.role == .going ? [0.03 * size.width] : []))
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .background(.bwBgSurfaceAlt)
            .clipShape(.rect(cornerRadius: BWRadius.md))
            Text(caption).bwFont(.caption).foregroundStyle(.bwTextSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
        .accessibilityAddTraits(.isImage)
    }
}
