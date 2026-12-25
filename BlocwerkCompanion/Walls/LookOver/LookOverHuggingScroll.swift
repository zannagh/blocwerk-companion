import SwiftUI

/// As high as what is in it up to `limit`, and scrolling where there is less room than that: large text never pushes a page's photo
/// or buttons off the screen.
struct LookOverHuggingScroll<Content: View>: View {
    var limit = CGFloat.infinity
    @ViewBuilder let content: Content

    @State private var height: CGFloat = 0

    var body: some View {
        ScrollView {
            content
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: min(height, limit))
    }
}
