import SwiftUI

/// A row that opens the same page of the instance in the browser: a title, a hint and an arrow out.
struct WebLinkRow: View {
    let title: String
    let hint: String
    let path: String

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button {
            if let url = instances.pageURL(path) {
                openURL(url)
            }
        } label: {
            layout {
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    Text(title).bwFont(.body).foregroundStyle(.bwText)
                    Text(hint).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                }
                Image(systemName: "arrow.up.right.square").foregroundStyle(.bwTextSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(instances.pageURL(path) == nil)
        .accessibilityHint("Opens in the browser")
    }

    /// At the largest texts the arrow goes below, so that the words have the whole width and none breaks inside.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
            : AnyLayout(HStackLayout(spacing: BWSpace.xl))
    }
}
