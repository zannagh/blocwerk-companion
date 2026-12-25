import SwiftUI

struct ChooseHomeContent: View {
    @State private var model: ChooseHomeModel
    @Environment(TabBarState.self) private var bar
    @Environment(\.openWall) private var openWall
    @Environment(\.goToWalls) private var goToWalls

    init(service: any ProfileService, publicWalls: PublicWallsAPI?, access: AccessRequestAPI?) {
        _model = State(initialValue: ChooseHomeModel(service: service, publicWalls: publicWalls, access: access))
    }

    var body: some View {
        BWPage {
            if model.couldNotRead {
                unread
            } else {
                BWPageTitle("Choose your home wall")
                Text("Home in the bar below then opens it with one tap. You can change it in your profile.")
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
                if let error = model.saveError {
                    BWNotice(text: error, kind: .danger)
                }
                picker
            }
        }
        .bwTopBar()
        // Again when the bar learns of a home wall: from its own read, or from the tap here.
        .task(id: bar.homeWallId) { await start() }
        // The bar read "none" after this page could not.
        .onChange(of: bar.home) {
            if model.couldNotRead {
                Task { await start() }
            }
        }
    }

    private func start() async {
        if let wallId = await model.start(bar) {
            openWall(wallId)
        }
    }

    private var unread: some View {
        BWEmptyState(
            title: "Home", message: "Your home wall could not be read. Check your connection and try again."
        ) {
            Button("Try again") { Task { await start() } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
    }

    @ViewBuilder
    private var picker: some View {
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
                pick(wall.id, wall.name)
            }
            publicSection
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
            Text("Public walls")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            ForEach(model.others) { wall in
                pick(wall.id, wall.name)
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

    private func pick(_ wallId: UUID, _ name: String) -> some View {
        Button { Task { await model.choose(wallId, bar: bar) } } label: {
            Text(name)
                .multilineTextAlignment(.center)
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .disabled(model.isSaving)
    }
}
