import SwiftUI

/// A person's name and picture as a link to their profile; plain when the reader may not see who it is.
struct AuthorLink<Label: View>: View {
    let author: FeedActor
    @ViewBuilder var label: Label

    /// A read-only reader has no account to open profiles with.
    @Environment(\.wallIsReadOnly) private var isReadOnly

    var body: some View {
        if let id = author.id, !isReadOnly {
            NavigationLink(value: WallRoute.member(id)) { label }
                .buttonStyle(.plain)
                .accessibilityHint("Opens their profile")
        } else {
            label
        }
    }
}
