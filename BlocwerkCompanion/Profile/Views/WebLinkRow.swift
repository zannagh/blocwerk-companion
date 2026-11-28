import SwiftUI

/// A row that opens the same page of the instance in the browser: a title, a hint and an arrow out.
struct WebLinkRow: View {
    let title: String
    let hint: String
    let path: String

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url = instances.pageURL(path) {
                openURL(url)
            }
        } label: {
            HStack(spacing: BWSpace.xl) {
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    Text(title).bwFont(.body).foregroundStyle(.bwText)
                    Text(hint).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right.square").foregroundStyle(.bwTextSecondary)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(instances.pageURL(path) == nil)
        .accessibilityHint("Opens in the browser")
    }
}
