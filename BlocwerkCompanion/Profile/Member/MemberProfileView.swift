import SwiftUI

/// Another member's profile, as the web shows it: the identity card and the progression, no settings. A member the
/// reader shares no wall with, or that is gone, is "Profile unavailable", as on the web. The menu reports or blocks
/// the person; a report needs the wall the profile was opened from.
struct MemberProfileView: View {
    let userId: UUID
    var wallId: UUID?

    @Environment(InstanceStore.self) private var instances
    @Environment(ModerationStore.self) private var moderation
    @State private var model: MemberProfileViewModel

    init(userId: UUID, wallId: UUID? = nil) {
        self.userId = userId
        self.wallId = wallId
        _model = State(initialValue: MemberProfileViewModel(userId: userId))
    }

    var body: some View {
        BWPage {
            HStack {
                BWBackTitle(title: "Profile")
                if case .loaded(let profile?) = model.state {
                    ModerationMenu(target: report(profile))
                }
            }
            content
        }
        .bwTopBar()
        .moderationPresenter()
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
                if moderation.isBlocked(profile.id) {
                    BWNotice(text: "You blocked \(profile.name). \(BlockText.consequence)", kind: .info)
                }
                MemberProgressionSection(model: model, service: service, progression: profile.progression)
            } else {
                BWEmptyState(title: "Profile unavailable", message: "This profile isn't available.")
            }
        }
    }

    private func report(_ profile: UserProfile) -> ReportTarget {
        ReportTarget(kind: .person, targetId: profile.id, wallId: wallId, author: ReportAuthor(id: profile.id, name: profile.name))
    }
}
