import SwiftUI

/// The App tab's home: one of the reader's walls, or none. A public wall they are not on, and a gym, show by their name;
/// others of those are picked in a sheet.
struct HomeCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    @Environment(InstanceStore.self) private var instances
    @Environment(TabBarState.self) private var bar
    /// The name of a home that is none of the reader's own walls.
    @State private var otherName: String?
    @State private var chooser: ChooseHomeModel?

    var body: some View {
        BWCard(title: "Home") {
            Picker("Home", selection: Binding(get: { profile.homePlace }, set: save)) {
                Text("None").tag(HomePlace?.none)
                ForEach(model.walls, id: \.id) { wall in
                    Text(wall.name).tag(HomePlace?.some(.wall(wall.id)))
                }
                if let unreadWall {
                    Text(model.wallsFailed ? "Not loaded" : "Loading…").tag(HomePlace?.some(unreadWall))
                }
                if let other {
                    Text(otherName ?? (profile.homeGym.id == nil ? "Another wall" : "Your gym")).tag(HomePlace?.some(other))
                }
            }
            .pickerStyle(.menu)
            .tint(.bwTextHeading)
            Text("Home in the bar below opens it with one tap.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if profile.homeGym != .unsupported {
                Button("Pick a public wall or a gym", action: choose)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            FieldError(text: model.errors[.home])
            if !model.wallsRead, model.wallsFailed {
                FieldError(text: "The walls could not be loaded. Check your connection and try again.")
            }
        }
        .task(id: other) { await readName() }
        .sheet(isPresented: Binding(get: { chooser != nil }, set: { chooser = $0 ? chooser : nil })) {
            if let chooser {
                ChooseHomeSheet(model: chooser, bar: bar) { Task { await model.load() } }
            }
        }
    }

    /// A gym, or a wall that is none of the reader's own; that is known only once their walls are read.
    private var other: HomePlace? {
        guard case .wall(let id) = profile.homePlace else {
            return profile.homePlace
        }
        return !model.wallsRead || model.walls.contains { $0.id == id } ? nil : .wall(id)
    }

    /// The home wall while the reader's walls are not read, so the picker is not empty.
    private var unreadWall: HomePlace? {
        if !model.wallsRead, case .wall = profile.homePlace {
            return profile.homePlace
        }
        return nil
    }

    private func readName() async {
        otherName = nil
        switch other {
        case .gym(let id):
            otherName = (try? await GymServices.service(for: instances)?.gym(id))?.name
        case .wall(let id):
            otherName = (try? await PublicWallsAPI(instance: instances.active)?.walls())?.first { $0.id == id }?.name
        case nil:
            break
        }
    }

    private func choose() {
        chooser = ChooseHomeModel(
            service: model.service, publicWalls: DebugLaunch.samplePublicWalls ?? PublicWallsAPI(instance: instances.active),
            gyms: GymServices.service(for: instances))
    }

    /// The bar follows at once, with what the instance stored.
    private func save(_ place: HomePlace?) {
        Task {
            let era = bar.resets
            await model.setHome(place)
            if bar.resets == era, let stored = model.profile {
                let own = model.wallsRead ? model.walls : nil
                bar.homeSaved(stored.homeWallId, standing: .choice(stored.homeWallId, own: own), gym: stored.homeGym.id)
            }
        }
    }
}
