import SwiftUI

/// The page's own title, in the content, with an optional action on the right.
struct BWPageTitle<Action: View>: View {
    let title: String
    @ViewBuilder var action: Action

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            Text(title)
                .bwFont(.pageTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            action
        }
    }
}

extension BWPageTitle where Action == EmptyView {
    init(_ title: String) {
        self.init(title: title) { EmptyView() }
    }
}
