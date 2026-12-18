import SwiftUI

/// "Report a problem with this content" on a public wall and its boulders: the instance's contact and support page, the
/// same for a reader who is signed out and one who is signed in. The page takes no prefill, so nothing about the wall
/// or the reader is sent; it asks to name the wall and link the boulder.
struct ReportProblemRow: View {
    /// The instance's contact page; the one the settings link to.
    static let path = "/support"

    var body: some View {
        WebLinkRow(
            title: "Report a problem with this content", hint: "Contact the operator of this server", path: Self.path)
    }
}
