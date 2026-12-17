import SwiftUI

/// The one-time agreement to the instance's community rules for an account that has only used the app: the rules open
/// the way Settings › Community rules opens them, and Agree records it. "Not now" keeps reading open; a held-back
/// control (or the next launch) brings the sheet back.
struct TermsSheet: View {
    @Environment(AuthStore.self) private var auth
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: BWSpace.xl) {
                    Text("Before you comment or add videos and photos, agree to this instance's community rules. You can read everything without agreeing.")
                        .bwFont(.body)
                        .foregroundStyle(.bwText)
                    WebLinkRow(title: "Community rules", hint: "What is allowed, and what happens to reports", path: "/terms")
                    if let failure = auth.termsFailure {
                        BWNotice(text: failure, kind: .danger)
                    }
                    Button(auth.isAgreeing ? "Saving…" : "I agree to the community rules") {
                        Task { await auth.agreeToTerms() }
                    }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(auth.isAgreeing)
                }
                .padding(BWSpace.xl)
            }
            .navigationTitle("Community rules")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Not now") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
