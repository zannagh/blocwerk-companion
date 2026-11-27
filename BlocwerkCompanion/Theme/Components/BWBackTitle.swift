import SwiftUI

/// A pushed page's title with the back button before it, like the web app's boulder page.
struct BWBackTitle: View {
    let title: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: BWSpace.xs) {
            Button("Back", systemImage: "chevron.left") { dismiss() }
                .buttonStyle(.bwIcon)
            BWPageTitle(title)
        }
    }
}
