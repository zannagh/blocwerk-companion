import SwiftUI

/// The gyms by name, with a search by name and town.
struct GymListSection: View {
    @Bindable var model: GymListModel
    let service: (any GymService)?
    /// The account the gyms are read for.
    let owner: String?

    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(TabBarState.self) private var bar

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
        if let words = model.starError {
            BWNotice(text: words, kind: .danger)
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
        let home = bar.homeGymId
        let favourites = model.favourites(home: home)
        if !favourites.isEmpty {
            group(title: "Favourites", gyms: favourites)
        }
        let followsAbove = !model.ownShown.isEmpty || !favourites.isEmpty
        let others = model.others(home: home)
        group(title: followsAbove && (!others.isEmpty || model.nextPage != nil) ? "Other gyms" : nil, gyms: others)
        if model.nextPage != nil {
            Button(model.isReadingMore ? "Loading..." : "Show more") { Task { await model.more(from: service) } }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(model.isReadingMore)
        }
    }

    /// The star beside the card; at accessibility sizes under it, so that the name keeps its words whole.
    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: BWSpace.xs))
            : AnyLayout(HStackLayout(spacing: BWSpace.xs))
        return layout { content() }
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
                row {
                    NavigationLink(value: WallRoute.gym(gym.id)) {
                        PlaceRow(symbol: "building.2", name: gym.name, detail: gym.isHidden ? "\(gym.address) · hidden" : gym.address)
                    }
                    .buttonStyle(.plain)
                    if let service, gym.hasStar, GymRouteSupport.shared.isOffered(.favourite, by: service) {
                        GymStarButton(gym: gym) { Task { await model.toggleStar(gym, from: service) } }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
