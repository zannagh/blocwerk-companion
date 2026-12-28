import SwiftUI

/// The boulder browser's card screens, as the web's `BoulderBrowser`: the landing (All, By Hold Type, By Style and,
/// with marks, My projects and Favorites) and the two card pages. Cards count families, as the list shows them.
struct BoulderBrowserView: View {
    @Binding var browse: BoulderBrowse
    let counts: BoulderBrowseCounts
    /// The style cards: the wall's styles that are not hidden.
    var styles = BoulderStyleCatalog.builtIn.offered()
    var holdTypes = BoulderHoldTypeFlags.all

    private let columns = [GridItem(.flexible(), spacing: BWSpace.m), GridItem(.flexible(), spacing: BWSpace.m)]
    private let landingColumns = [GridItem(.flexible(), spacing: BWSpace.xl), GridItem(.flexible(), spacing: BWSpace.xl)]

    var body: some View {
        switch browse {
        case .holdTypes:
            page(holdTypes) { .holdType($0) }
        case .styles:
            page(styles) { .style($0) }
        default:
            landing
        }
    }

    private var landing: some View {
        VStack(spacing: BWSpace.xl) {
            BoulderBrowseCard(
                label: "All boulders", icon: BoulderScope.all.icon, count: counts.all, shape: .hero, alwaysOpens: true
            ) { browse = .list(.all) }
            LazyVGrid(columns: landingColumns, spacing: BWSpace.xl) {
                if counts.withHoldTypes > 0 {
                    BoulderBrowseCard(
                        label: "By Hold Type", icon: "browse-holdtypes", count: counts.withHoldTypes, shape: .tall(tone: .bwSecondaryTint)
                    ) { browse = .holdTypes }
                }
                if counts.withStyles > 0 {
                    BoulderBrowseCard(
                        label: "By Style", icon: "browse-styles", count: counts.withStyles, shape: .tall(tone: .bwStarGold)
                    ) { browse = .styles }
                }
                if let projects = counts.projects, projects > 0 {
                    BoulderBrowseCard(
                        label: "My projects", icon: BoulderScope.projects.icon, count: projects, shape: .mine(tone: .bwStepDone)
                    ) { browse = .list(.projects) }
                }
                if let favorites = counts.favorites, favorites > 0 {
                    BoulderBrowseCard(
                        label: "Favourites", icon: BoulderScope.favorites.icon, count: favorites, shape: .mine(tone: .bwAccent)
                    ) { browse = .list(.favorites) }
                }
            }
            if counts.projects == 0 || counts.favorites == 0 {
                Text("Mark boulders as Project or Favourite to filter them here.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func page(_ options: [BoulderStyleOption], scope: @escaping (BoulderStyleOption) -> BoulderScope) -> some View {
        LazyVGrid(columns: columns, spacing: BWSpace.m) {
            ForEach(options, id: \.flag) { option in
                BoulderBrowseCard(label: option.label, icon: option.icon, count: counts.count(of: scope(option))) {
                    browse = .list(scope(option))
                }
            }
        }
    }
}
