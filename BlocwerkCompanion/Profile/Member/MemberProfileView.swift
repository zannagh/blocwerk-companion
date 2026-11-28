import SwiftUI

/// Another member's profile, as the web shows it: the identity card and the progression, no settings. A member the
/// reader shares no wall with, or that is gone, is "Profile unavailable", as on the web.
struct MemberProfileView: View {
    let userId: UUID

    @Environment(InstanceStore.self) private var instances
    @State private var model: MemberProfileViewModel

    init(userId: UUID) {
        self.userId = userId
        _model = State(initialValue: MemberProfileViewModel(userId: userId))
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: "Profile")
            content
        }
        .bwTopBar()
        .refreshable { await model.load(from: service) }
        .task(id: service?.cacheIdentity) { await model.load(from: service) }
    }

    private var service: (any ProfileService)? {
        ProfileServices.current(instances: instances)
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            BWLoadingText()
        case .failed(let message):
            BWEmptyState(title: "Profile is not available", message: message) {
                Button("Try again") { Task { await model.load(from: service) } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        case .loaded(let profile):
            if let profile {
                MemberIdentityCard(profile: profile)
                MemberProgressionSection(model: model, service: service, progression: profile.progression)
            } else {
                BWEmptyState(title: "Profile unavailable", message: "This profile isn't available.")
            }
        }
    }
}
