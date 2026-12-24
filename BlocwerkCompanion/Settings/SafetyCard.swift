import SwiftUI

/// Settings › Community and safety: the people the reader blocked, the instance's community rules and its support
/// page, which says how to reach the operator, report and block.
struct SafetyCard: View {
    @Environment(AuthStore.self) private var auth
    @Environment(ModerationStore.self) private var moderation

    var body: some View {
        BWCard(title: "Community and safety") {
            if auth.state.isSignedIn {
                NavigationLink {
                    BlockedPeopleView()
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .systemSwipeBack()
                } label: {
                    HStack {
                        SettingsLinkRow(title: "Blocked people")
                        if !moderation.blocked.isEmpty {
                            Text("\(moderation.blocked.count)")
                                .bwFont(.small)
                                .foregroundStyle(.bwTextSecondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                Divider()
            }
            WebLinkRow(title: "Community rules", hint: "What is allowed, and what happens to reports", path: "/terms")
            WebLinkRow(title: "Contact and support", hint: "Reach the operator, report a problem, delete your account", path: "/support")
        }
    }
}
