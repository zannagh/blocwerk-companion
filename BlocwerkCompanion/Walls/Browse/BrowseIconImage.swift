import SwiftUI

/// One of the web's boulder-browser icons (the `BrowseIcons` assets: line drawings on a 24 x 24 grid), drawn in the
/// foreground colour.
struct BrowseIconImage: View {
    let name: String
    var size: CGFloat = 24

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
