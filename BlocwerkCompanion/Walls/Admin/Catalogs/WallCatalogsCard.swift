import SwiftUI

/// Wall Settings › Styles and hold types: the way to the two pages. No row where the instance does not offer the list.
struct WallCatalogsCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var models: [WallCatalogModel]

    init(wallId: UUID) {
        _models = State(initialValue: WallCatalogKind.allCases.map { WallCatalogModel(wallId: wallId, kind: $0) })
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if models.contains(where: { $0.catalog != nil }) {
                BWCard(title: "Styles and hold types") {
                    ForEach(models.filter { $0.catalog != nil }, id: \.kind) { model in
                        NavigationLink {
                            WallCatalogPage(model: model)
                                .toolbarVisibility(.hidden, for: .navigationBar)
                                .systemSwipeBack()
                        } label: {
                            SettingsLinkRow(title: model.kind.title)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .task {
            for model in models {
                await model.load(from: WallCatalogServices.current(instances: instances))
            }
        }
    }
}
