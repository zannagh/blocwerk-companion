import SwiftUI

/// Stands where a held-back write control would be (the comment box, "Add video") until the account agreed; a tap
/// brings the agreement sheet back.
struct TermsRequiredButton: View {
    /// What agreeing allows, after "Agree to the rules to".
    let action: String
    var compact = false

    @Environment(AuthStore.self) private var auth

    var body: some View {
        Button(Self.title(action), systemImage: "checkmark.seal") { Task { await auth.reopenTerms() } }
            .buttonStyle(BWSecondaryButtonStyle(compact: compact, fullWidth: !compact))
            .accessibilityHint("Opens the community rules")
    }

    static func title(_ action: String) -> String {
        "Agree to the rules to \(action)"
    }
}
