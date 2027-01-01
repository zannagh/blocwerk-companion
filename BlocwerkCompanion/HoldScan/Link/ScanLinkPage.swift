import SwiftUI

/// "Link to a hold": the wall, then one of its products or one the search finds.
struct ScanLinkPage: View {
    @State private var model: ScanLinkModel
    @State private var searches = false
    @State private var goesOn = false

    init(model: ScanLinkModel) {
        _model = State(wrappedValue: model)
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: "Link to a hold")
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let walls = model.walls {
                if walls.isEmpty {
                    BWNotice(text: ScanLinkText.noWalls, kind: .info)
                } else {
                    wallRow(walls)
                    products
                }
            } else if model.failure == nil {
                BWLoadingText()
            } else {
                Button("Try again") { Task { await model.load() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .bwTopBar()
        .environment(\.wallDataSource, model.source.pictures)
        .task { await model.load() }
        .sheet(isPresented: $searches) { search }
        .navigationDestination(isPresented: $goesOn) {
            ScanLinkSetPage(model: model)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .systemSwipeBack()
        }
    }

    private func wallRow(_ walls: [MeWall]) -> some View {
        HStack {
            Text("Wall").bwFont(.secondary).foregroundStyle(.bwText)
            Spacer()
            WrappingMenu(name: "Wall", value: model.wall?.name ?? "") {
                Picker("Wall", selection: Binding(
                    get: { model.wall?.id },
                    set: { id in
                        if let wall = walls.first(where: { $0.id == id }) {
                            Task { await model.choose(wall) }
                        }
                    })
                ) {
                    ForEach(walls, id: \.id) { Text($0.name).tag(UUID?.some($0.id)) }
                }
            }
        }
    }

    @ViewBuilder
    private var products: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Product").bwFont(.secondary).foregroundStyle(.bwTextHeading)
            ScanLinkSearchField { searches = true }
        }
        if model.wallProducts == nil {
            BWLoadingText()
        } else if !model.shownProducts.isEmpty {
            BWCard(title: "On \(model.wall?.name ?? "the wall")") {
                ForEach(model.shownProducts) { product in
                    ScanLinkProductRow(
                        product: product, wallId: model.wall?.id, isOn: model.picked?.id == product.id
                    ) {
                        Task { await model.pick(product.id) }
                    }
                }
            }
        }
        Button("Next") { goesOn = true }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(model.picked == nil)
    }

    @ViewBuilder
    private var search: some View {
        if let wall = model.wall {
            HoldProductPickerSheet(
                model: HoldProductPickerModel(source: model.source.search(wall.id)) { product in
                    Task { await model.pick(product.id) }
                },
                present: model.picked?.id)
        }
    }
}
