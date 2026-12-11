import SwiftUI

/// "Sign in to log ticks" (or comment, rate, …) where a read-only wall would have a write control: it opens the
/// sign-in.
struct SignInPrompt: View {
    /// What signing in allows, after "Sign in to".
    let action: String
    var compact = false

    @Environment(\.openSignIn) private var openSignIn

    var body: some View {
        Button(Self.title(action), systemImage: "person.crop.circle") { openSignIn?() }
            .buttonStyle(BWSecondaryButtonStyle(compact: compact, fullWidth: !compact))
            .disabled(openSignIn == nil)
            .accessibilityHint("Opens the sign-in")
    }

    static func title(_ action: String) -> String {
        "Sign in to \(action)"
    }
}
