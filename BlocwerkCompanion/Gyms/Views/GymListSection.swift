import SwiftUI

/// The gyms by name, with a search by name and town.
struct GymListSection: View {
    @Bindable var model: GymListModel
    let service: (any GymService)?
    /// The account the gyms are read for.
    let owner: String?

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
        if !model.ownShown.isEmpty {
            group(title: "Your gyms", gyms: model.ownShown)
        }
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
            Button("Try again") { Task { await model.load(from: service, owner: owner) } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        if let gyms = model.listed {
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
        if gyms.isEmpty && model.ownShown.isEmpty {
            BWEmptyState(message: model.isSearching ? "No gym matches. You can suggest it." : "No gyms yet. Suggest the first one!")
        }
        let followsOwn = !model.ownShown.isEmpty && (!gyms.isEmpty || model.nextPage != nil)
        group(title: followsOwn ? "Other gyms" : nil, gyms: gyms)
        if model.nextPage != nil {
            Button(model.isReadingMore ? "Loading..." : "Show more") { Task { await model.more(from: service) } }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(model.isReadingMore)
        }
    }

    private func group(title: String?, gyms: [Gym]) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let title {
                Text(title)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
            }
            ForEach(gyms) { gym in
                NavigationLink(value: WallRoute.gym(gym.id)) {
                    PlaceRow(symbol: "building.2", name: gym.name, detail: gym.isHidden ? "\(gym.address) · hidden" : gym.address)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
