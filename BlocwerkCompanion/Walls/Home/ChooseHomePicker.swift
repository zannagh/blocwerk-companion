import SwiftUI

/// What can be home: the reader's walls, public ones, then the gyms.
struct ChooseHomePicker: View {
    let model: ChooseHomeModel
    let bar: TabBarState

    @Environment(\.goToWalls) private var goToWalls

    var body: some View {
        if let error = model.saveError {
            BWNotice(text: error, kind: .danger)
        }
        switch model.mine {
        case .loading:
            BWLoadingText(text: "Loading walls…")
        case .failed:
            BWEmptyState(message: "The walls could not be loaded. Check your connection and try again.") {
                Button("Try again") { Task { await model.load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        case .loaded(let walls):
            if walls.isEmpty {
                noWall
            }
            ForEach(walls, id: \.id) { wall in
                pick(.wall(wall.id), wall.name)
            }
            publicSection
            gymSection
        }
    }

    private var noWall: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text("You're not a member of any wall yet.")
                .bwFont(.body)
                .foregroundStyle(.bwText)
            if let goToWalls {
                Button("Create or join a wall", action: goToWalls)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
    }

    @ViewBuilder
    private var publicSection: some View {
        if !model.others.isEmpty || model.nextPage != nil {
            title("Public walls")
            ForEach(model.others) { wall in
                pick(.wall(wall.id), wall.name)
            }
            if model.publicFailed {
                BWNotice(text: "Public walls are not available right now.")
            }
            if model.nextPage != nil {
                Button("More public walls") { Task { await model.loadMore() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    @ViewBuilder
    private var gymSection: some View {
        if !model.gyms.isEmpty || model.nextGyms != nil {
            title("Gyms")
            ForEach(model.gyms) { gym in
                pick(.gym(gym.id), gym.name)
            }
            if model.gymsFailed {
                BWNotice(text: "The gyms could not be loaded.")
            }
            if model.nextGyms != nil {
                Button("More gyms") { Task { await model.loadMoreGyms() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .bwFont(.sectionTitle)
            .foregroundStyle(.bwTextHeading)
            .accessibilityAddTraits(.isHeader)
    }

    private func pick(_ place: HomePlace, _ name: String) -> some View {
        Button { Task { await model.choose(place, bar: bar) } } label: {
            Text(name)
                .multilineTextAlignment(.center)
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .disabled(model.isSaving)
    }
}
