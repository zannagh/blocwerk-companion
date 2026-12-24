import SwiftUI

/// Shows its content at the top of the window, over everything the page draws after it or around it: a card's border,
/// buttons on the photo, the bars and a sheet. Only the screen's edge cuts it. It is laid out as if it stood where it
/// is written, takes no touches, and goes when this view goes.
struct TopOfWindow<Content: View>: UIViewRepresentable {
    @ViewBuilder let content: Content

    func makeUIView(context: Context) -> TopOfWindowAnchor {
        TopOfWindowAnchor()
    }

    func updateUIView(_ anchor: TopOfWindowAnchor, context: Context) {
        anchor.show(AnyView(content.environment(\.self, context.environment)))
    }

    static func dismantleUIView(_ anchor: TopOfWindowAnchor, coordinator: ()) {
        anchor.takeAway()
    }
}
