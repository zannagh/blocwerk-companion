import SwiftUI

/// The App tab's home wall: one of the reader's walls, or none. A public wall they are not on shows by its name.
struct HomeWallCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    @Environment(InstanceStore.self) private var instances
    @Environment(TabBarState.self) private var bar
    @State private var publicName: String?

    var body: some View {
        BWCard(title: "Home wall") {
            Picker("Home wall", selection: Binding(get: { profile.homeWallId }, set: save)) {
                Text("None").tag(UUID?.none)
                ForEach(model.walls, id: \.id) { wall in
                    Text(wall.name).tag(UUID?.some(wall.id))
                }
                if let unreadWall {
                    Text(model.wallsFailed ? "Not loaded" : "Loading…").tag(UUID?.some(unreadWall))
                }
                if let otherWall {
                    Text(publicName ?? "Another wall").tag(UUID?.some(otherWall))
                }
            }
            .pickerStyle(.menu)
            .tint(.bwTextHeading)
            Text("Home in the bar below opens it with one tap.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            FieldError(text: model.errors[.homeWall])
            if !model.wallsRead, model.wallsFailed {
                FieldError(text: "The walls could not be loaded. Check your connection and try again.")
            }
        }
        .task(id: otherWall) { await readName() }
    }

    /// A home wall that is none of the reader's own; known only once their walls are read.
    private var otherWall: UUID? {
        guard model.wallsRead else {
            return nil
        }
        return profile.homeWallId.flatMap { id in model.walls.contains { $0.id == id } ? nil : id }
    }

    /// The home wall while the reader's walls are not read, so the picker is not empty.
    private var unreadWall: UUID? {
        model.wallsRead ? nil : profile.homeWallId
    }

    private func readName() async {
        publicName = nil
        guard let otherWall, let api = PublicWallsAPI(instance: instances.active) else {
            return
        }
        publicName = (try? await api.walls())?.first { $0.id == otherWall }?.name
    }

    /// The bar follows at once, with what the instance stored.
    private func save(_ wallId: UUID?) {
        Task {
            let era = bar.resets
            await model.setHomeWall(wallId)
            if bar.resets == era, let stored = model.profile {
                let own = model.wallsRead ? model.walls : nil
                bar.homeSaved(stored.homeWallId, standing: .choice(stored.homeWallId, own: own))
            }
        }
    }
}
