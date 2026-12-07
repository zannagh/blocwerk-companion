import SwiftUI

/// A scrolling page on the app background, with the web app's page padding.
struct BWPage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xxl) {
                content
            }
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(BWSpace.xxl)
        }
        .scrollDismissesKeyboard(.interactively)
        .holdsStillUnderLens()
        .background(.bwBg)
    }
}
