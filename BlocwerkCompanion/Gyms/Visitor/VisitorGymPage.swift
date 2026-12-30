import SwiftUI

/// A visitor's gym: the same pages as with an account, without what needs one.
struct VisitorGymPage: View {
    @State private var model: VisitorGymModel
    @State private var page: GymPageTab?
    @Environment(\.prefersFontGrades) private var prefersFont

    init(gymId: UUID, api: VisitorGymAPI) {
        _model = State(initialValue: VisitorGymModel(gymId: gymId, api: api))
    }

    var body: some View {
        // One view whichever page shows, so what hangs on it is not set up twice.
        ZStack {
            if let gym = model.gym {
                pager(of: gym)
            } else {
                BWPage { waiting }
            }
        }
        .bwTopBar()
        .refreshable { await model.load() }
        .task { await model.load() }
        .onChange(of: prefersFont, initial: true) { model.map.usesFont = prefersFont }
    }

    private func pager(of gym: VisitorGym) -> some View {
        GymPager(map: model.map.isShown ? model.map : nil, asked: $page) {
            BWPageTitle(gym.name)
            if model.map.isShown, let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
        } info: {
            GymAddressCard(name: gym.name, address: gym.address)
            SignInPrompt(action: "log your climbs here")
        } mapPage: {
            GymMapPage(model: model.map, service: model.service, loads: model.loads, isLoggable: false)
        } sections: {
            GymListPage(
                model: model.map, service: model.service, loads: model.loads, hasMap: model.map.isShown, error: model.error,
                showOnMap: showOnMap
            ) {
                EmptyView()
            } more: {
                EmptyView()
            }
        }
    }

    private func showOnMap() {
        model.map.showOnMap()
        withAnimation(.easeOut(duration: 0.18)) { page = .map }
    }

    @ViewBuilder
    private var waiting: some View {
        if model.isMissing {
            BWPageTitle("Gym")
            BWEmptyState(message: "Gym not found.") { SignInPrompt(action: "see more", compact: true) }
        } else if let error = model.error {
            BWEmptyState(message: error) {
                Button("Try again") { Task { await model.load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        } else {
            BWLoadingText()
        }
    }
}
