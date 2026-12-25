import SwiftUI

/// Beside each other; one above the other at the accessibility text sizes, so nothing is cut off.
struct AdaptiveRow<Content: View>: View {
    @ViewBuilder let content: Content

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
            : AnyLayout(HStackLayout(alignment: .center, spacing: BWSpace.l))
        layout {
            content
        }
    }
}
