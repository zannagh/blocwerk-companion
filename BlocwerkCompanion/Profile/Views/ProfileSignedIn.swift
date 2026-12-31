import SwiftUI

/// What a signed-in Profile shows: the identity card, the tabs and the chosen screen, then this iPhone's key.
struct ProfileSignedIn: View {
    let account: Account?
    @Binding var section: ProfileSection
    let service: (any ProfileService)?

    @State private var model: ProfileViewModel?
    @Environment(ProfileNavigator.self) private var navigator

    var body: some View {
        Group {
            if let model {
                content(model)
            } else {
                BWLoadingText()
            }
            AccountCard(account: account)
        }
        .task(id: service?.cacheIdentity) {
            guard let service else {
                return
            }
            let model = ProfileViewModel(service: service)
            self.model = model
            await model.load()
        }
        // Asked for from elsewhere: the tab with the public walls card, once the profile says which that is.
        .onChange(of: navigator.showsPublicSharing && model?.profile != nil, initial: true) { _, wanted in
            if wanted, let profile = model?.profile {
                section = profile.publicSharingSection
            }
        }
    }

    /// The chosen tab, or App when this account does not get it.
    private var shownSection: Binding<ProfileSection> {
        Binding(get: { section.shown(for: account) }, set: { section = $0 })
    }

    @ViewBuilder
    private func content(_ model: ProfileViewModel) -> some View {
        switch model.state {
        case .loading:
            BWLoadingText()
        case .failed(let message):
            BWEmptyState(title: "Profile is not available", message: message) {
                Button("Try again") { Task { await model.load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        case .loaded(let profile):
            ProfileIdentityCard(profile: profile, model: model)
            AttentionProfileRow()
            ProfileTabChips(sections: ProfileSection.available(for: account), selection: shownSection)
            switch shownSection.wrappedValue {
            case .app: ProfileAppSection(profile: profile, model: model)
            case .account: ProfileAccountSection(profile: profile, model: model)
            case .topLogger: ProfileTopLoggerSection()
            }
        }
    }
}
