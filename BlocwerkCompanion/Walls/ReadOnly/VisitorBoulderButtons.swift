import SwiftUI

/// A member's controls on a boulder as a signed-out visitor sees them, as the website's `VisitorBoulderButtons`: they
/// look usable, and a tap only asks for an account. Nothing for somebody signed in, on a draft, or without a pill.
struct VisitorBoulderButtons: View {
    let part: VisitorBoulderPart
    var isDraft = false

    @Environment(\.askVisitor) private var ask
    @Environment(AuthStore.self) private var auth: AuthStore?

    static func offers(isSignedIn: Bool, canAsk: Bool, isDraft: Bool) -> Bool {
        !isSignedIn && canAsk && !isDraft
    }

    var body: some View {
        if let ask, Self.offers(isSignedIn: auth?.state.isSignedIn == true, canAsk: true, isDraft: isDraft) {
            control(ask)
        }
    }

    @ViewBuilder
    private func control(_ ask: @escaping (VisitorAction) -> Void) -> some View {
        switch part {
        case .ascent:
            AttemptBar(hint: "Needs an account") { _ in ask(.log) }
        case .vote:
            Button("Felt like…") { ask(.vote) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityHint("Needs an account")
        case .style:
            Button("Say what it is like") { ask(.style) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityHint("Needs an account")
        case .saves:
            MarkToggles(isProject: false, isFavourite: false, setProject: { _ in ask(.save) }, setFavourite: { _ in ask(.save) })
        case .rating:
            RatingPicker(stars: nil) { _ in ask(.rate) }
        case .comment:
            Button("Write a comment") { ask(.comment) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .accessibilityHint("Needs an account")
        case .video:
            Button("Add a beta video", systemImage: "plus") { ask(.video) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .accessibilityHint("Needs an account")
        }
    }
}
