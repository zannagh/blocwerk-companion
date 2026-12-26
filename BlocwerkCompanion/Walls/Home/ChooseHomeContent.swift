import SwiftUI

/// Home without a home: asks for one, and opens it.
struct ChooseHomeContent: View {
    @State private var model: ChooseHomeModel
    @Environment(TabBarState.self) private var bar
    @Environment(\.openWall) private var openWall
    @Environment(WallNavigator.self) private var navigator

    init(service: any ProfileService, publicWalls: PublicWallsAPI?, access: AccessRequestAPI?, gyms: (any GymService)?) {
        _model = State(initialValue: ChooseHomeModel(service: service, publicWalls: publicWalls, access: access, gyms: gyms))
    }

    var body: some View {
        BWPage {
            if model.couldNotRead {
                unread
            } else {
                BWPageTitle("Choose your home")
                Text("Home in the bar below then opens it with one tap. You can change it in your profile.")
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
                ChooseHomePicker(model: model, bar: bar)
            }
        }
        .bwTopBar()
        // Again when the bar learns of a home: from its own read, or from the tap here.
        .task(id: bar.homePlace) { await start() }
        // The bar read "none" after this page could not.
        .onChange(of: bar.home) {
            if model.couldNotRead {
                Task { await start() }
            }
        }
    }

    private func start() async {
        switch await model.start(bar) {
        case .wall(let id): openWall(id)
        // Home stays highlighted, as it is what opened the page.
        case .gym(let id): navigator.pages = [.gym(id)]
        case nil: break
        }
    }

    private var unread: some View {
        BWEmptyState(
            title: "Home", message: "Your home could not be read. Check your connection and try again."
        ) {
            Button("Try again") { Task { await start() } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
    }
}
