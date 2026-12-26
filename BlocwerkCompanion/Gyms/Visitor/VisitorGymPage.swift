import SwiftUI

/// A visitor's gym: its map where it has one to draw, else the list of its sections.
struct VisitorGymPage: View {
    @State private var model: VisitorGymModel
    @Environment(\.prefersFontGrades) private var prefersFont

    init(gymId: UUID, api: VisitorGymAPI) {
        _model = State(initialValue: VisitorGymModel(gymId: gymId, api: api))
    }

    var body: some View {
        // One view whichever page shows, so what hangs on it is not set up twice.
        ZStack {
            if model.map.isShown, let gym = model.gym {
                GymMapPage(
                    model: model.map, service: model.service, loads: model.loads, isLoggable: false,
                    notices: model.error.map { [GymMapNotice(text: $0)] } ?? []
                ) {
                    head(gym)
                } rest: {
                    prompt
                }
            } else {
                BWPage { page }
            }
        }
        .bwTopBar()
        .refreshable { await model.load() }
        .task { await model.load() }
        .onChange(of: prefersFont, initial: true) { model.map.usesFont = prefersFont }
    }

    @ViewBuilder
    private var page: some View {
        if let gym = model.gym {
            VStack(alignment: .leading, spacing: BWSpace.xs) { head(gym) }
            GymSectionsList(gymId: model.gymId, sections: model.map.sections, error: model.error)
            prompt
        } else if model.isMissing {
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

    @ViewBuilder
    private func head(_ gym: VisitorGym) -> some View {
        BWPageTitle(gym.name)
        Text(gym.address).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
    }

    private var prompt: some View {
        SignInPrompt(action: "log your climbs here")
    }
}
