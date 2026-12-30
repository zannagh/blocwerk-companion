import SwiftUI

/// The gym's page with its sections: what is above them, then floor by floor. A section opens in the list's place, and the
/// way back finds the list where it was. Without a map each one leads to its page.
struct GymListPage<Above: View, More: View>: View {
    let model: GymMapModel
    let service: any GymService
    let loads: Int
    let hasMap: Bool
    /// Without a map: the read of the sections that failed.
    var error: String?
    let showOnMap: () -> Void
    @ViewBuilder let above: Above
    @ViewBuilder let more: More

    @State private var isFiltering = false

    var body: some View {
        let open = model.isList ? model.open : nil
        ZStack {
            BWPage {
                above
                list
                more
            }
            .opacity(open == nil ? 1 : 0)
            .accessibilityHidden(open != nil)
            .allowsHitTesting(open == nil)
            if let open {
                opened(open).id(open.id)
            }
        }
    }

    private func opened(_ section: GymSection) -> some View {
        BWPage {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                GymMapPanelHead(model: model, showsGrip: false)
                GymMapSectionBoulders(model: model, sectionId: section.id, service: service, loads: loads, showOnMap: showOnMap)
            }
        }
    }

    @ViewBuilder
    private var list: some View {
        if hasMap {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                bar
                if isFiltering {
                    VStack(alignment: .leading, spacing: BWSpace.m) {
                        GymMapFilterPicker(model: model) { isFiltering = false }
                    }
                    .bwCard(padding: BWSpace.xl)
                }
                ForEach(model.listed) { group in
                    if let name = group.name {
                        Text(name)
                            .bwFont(.itemName)
                            .foregroundStyle(.bwTextSecondary)
                            .padding(.top, BWSpace.m)
                            .accessibilityAddTraits(.isHeader)
                    }
                    ForEach(group.sections) { GymMapSectionCard(model: model, section: $0) }
                }
            }
        } else {
            GymSectionsList(gymId: model.gymId, sections: model.sections, error: error)
        }
    }

    @ViewBuilder
    private var bar: some View {
        HStack(spacing: BWSpace.m) {
            Text(model.listTitle)
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if model.isFilterable {
                GymFilterButton(isSet: model.filter.isSet) { isFiltering.toggle() }
            }
        }
        if model.filter.isSet {
            Text(model.filterWords).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }
}
