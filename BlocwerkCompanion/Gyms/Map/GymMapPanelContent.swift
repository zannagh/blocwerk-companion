import SwiftUI

/// What the panel and the list hold: the filter's pickers, the open section, or the floor's sections and then the rest of
/// the gym's page.
struct GymMapPanelContent<Rest: View>: View {
    let model: GymMapModel
    let service: any GymService
    /// The page's reads, so the open section is read again with it.
    let loads: Int
    /// Climbs can be logged here by grade.
    let isLoggable: Bool
    @ViewBuilder let rest: Rest

    var body: some View {
        if model.isFiltering {
            GymMapFilterPicker(model: model)
        } else if let boulder = model.tapped {
            GymMapBoulderSheet(model: model, boulder: boulder, isLoggable: isLoggable)
                .id(boulder.id)
        } else if let open = model.open {
            GymMapSectionBoulders(model: model, sectionId: open.id, service: service, loads: loads)
                .id(open.id)
        } else {
            let onFloor = model.onFloor
            if onFloor.isEmpty, isLoggable {
                Text("There is no section to tap here yet. You can still log what you climbed by its grade, below.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            ForEach(onFloor) { GymMapSectionCard(model: model, section: $0) }
            if !model.offMap.isEmpty {
                Text("Not on the map")
                    .bwFont(.overline)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.top, BWSpace.m)
                    .accessibilityAddTraits(.isHeader)
                ForEach(model.offMap) { GymMapSectionCard(model: model, section: $0) }
            }
            VStack(alignment: .leading, spacing: BWSpace.xxl) { rest }
                .padding(.top, BWSpace.m)
        }
    }
}
