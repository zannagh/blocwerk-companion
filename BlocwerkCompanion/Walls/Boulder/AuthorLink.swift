import SwiftUI

/// A person's name and picture as a link to their profile; plain when the reader may not see who it is.
struct AuthorLink<Label: View>: View {
    let author: FeedActor
    /// The wall it is shown on, so the profile can report the person on it.
    var wallId: UUID?
    @ViewBuilder var label: Label

    /// A read-only reader has no account to open profiles with.
    @Environment(\.wallGates) private var gates

    var body: some View {
        if let id = author.id, gates.linksProfiles {
            NavigationLink(value: WallRoute.member(id, wallId: wallId)) { label }
                .buttonStyle(.plain)
                .accessibilityHint("Opens their profile")
        } else {
            label
        }
    }
}
