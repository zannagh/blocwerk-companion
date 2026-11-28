import SwiftUI

/// The boulder browser's card screens, as the web's `BoulderBrowser`: the landing (All, By Hold Type, By Style and,
/// with marks, My projects and Favorites) and the two card pages. Cards count families, as the list shows them.
struct BoulderBrowserView: View {
    @Binding var browse: BoulderBrowse
    let counts: BoulderBrowseCounts

    private let columns = [GridItem(.flexible(), spacing: BWSpace.m), GridItem(.flexible(), spacing: BWSpace.m)]

    var body: some View {
        switch browse {
        case .holdTypes:
            page(BoulderHoldTypeFlags.all) { .holdType($0) }
        case .styles:
            page(BoulderStyleFlags.all) { .style($0) }
        default:
            landing
        }
    }

    private var landing: some View {
        VStack(spacing: BWSpace.m) {
            BoulderBrowseCard(
                label: "All boulders", symbol: BoulderScope.all.symbol, count: counts.all, isHero: true, alwaysOpens: true
            ) { browse = .list(.all) }
            LazyVGrid(columns: columns, spacing: BWSpace.m) {
                BoulderBrowseCard(label: "By Hold Type", symbol: "hand.raised", count: counts.withHoldTypes) {
                    browse = .holdTypes
                }
                BoulderBrowseCard(label: "By Style", symbol: "sparkles", count: counts.withStyles) { browse = .styles }
                if let projects = counts.projects {
                    BoulderBrowseCard(label: "My projects", symbol: BoulderScope.projects.symbol, count: projects) {
                        browse = .list(.projects)
                    }
                }
                if let favorites = counts.favorites {
                    BoulderBrowseCard(label: "Favorites", symbol: BoulderScope.favorites.symbol, count: favorites) {
                        browse = .list(.favorites)
                    }
                }
            }
        }
    }

    private func page(_ options: [BoulderStyleOption], scope: @escaping (BoulderStyleOption) -> BoulderScope) -> some View {
        LazyVGrid(columns: columns, spacing: BWSpace.m) {
            ForEach(options, id: \.flag) { option in
                BoulderBrowseCard(label: option.label, symbol: option.symbol, count: counts.count(of: scope(option))) {
                    browse = .list(scope(option))
                }
            }
        }
    }
}
