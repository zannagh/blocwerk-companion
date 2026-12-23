import SwiftUI

/// The gyms by name, with a search by name and town.
struct GymListSection: View {
    @Bindable var model: GymListModel
    let service: (any GymService)?

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        fields {
            BWInputField(title: "Search by name", text: $model.name)
            BWInputField(title: "Town", text: $model.town)
        }
        .autocorrectionDisabled()
        .submitLabel(.search)
        if model.hasTownAlone {
            Text("Type the gym's name too: the town narrows the search.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
            Button("Try again") { Task { await model.load(from: service) } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        if let gyms = model.gyms {
            list(gyms)
        } else if model.error == nil {
            BWLoadingText()
        }
    }

    /// Side by side, so that the matches show above the keyboard of a small iPhone; larger text needs a line for each.
    private var fields: AnyLayout {
        textSize > .xLarge ? AnyLayout(VStackLayout(spacing: BWSpace.m)) : AnyLayout(HStackLayout(spacing: BWSpace.m))
    }

    @ViewBuilder
    private func list(_ gyms: [Gym]) -> some View {
        if gyms.isEmpty {
            BWEmptyState(message: model.isSearching ? "No gym matches. You can suggest it." : "No gyms yet. Suggest the first one!")
        }
        VStack(spacing: BWSpace.m) {
            ForEach(gyms) { gym in
                NavigationLink(value: WallRoute.gym(gym.id)) {
                    PlaceRow(symbol: "building.2", name: gym.name, detail: gym.address)
                }
                .buttonStyle(.plain)
            }
        }
        if model.nextPage != nil {
            Button(model.isReadingMore ? "Loading..." : "Show more") { Task { await model.more(from: service) } }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(model.isReadingMore)
        }
    }
}
