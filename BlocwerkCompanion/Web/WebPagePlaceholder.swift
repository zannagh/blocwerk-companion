import SwiftUI

/// A tab whose page is not native yet.
struct WebPagePlaceholder: View {
    let title: String
    let path: String

    var body: some View {
        BWPage {
            BWPageTitle(title)
            WebPageCard(path: path, message: "This page is on the web for now.")
        }
        .bwTopBar()
    }
}
