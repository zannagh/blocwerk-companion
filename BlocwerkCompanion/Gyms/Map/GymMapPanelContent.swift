import SwiftUI

/// What the panel over the map holds: the filter's pickers, the tapped boulder or the open section.
struct GymMapPanelContent: View {
    let model: GymMapModel
    let service: any GymService
    /// The page's reads, so the open section is read again with it.
    let loads: Int
    /// Climbs can be logged here.
    let isLoggable: Bool

    var body: some View {
        if model.isFiltering {
            GymMapFilterPicker(model: model, done: model.toggleFiltering)
        } else if let boulder = model.tapped {
            GymMapBoulderSheet(model: model, boulder: boulder, isLoggable: isLoggable)
                .id(boulder.id)
        } else if let open = model.open {
            GymMapSectionBoulders(model: model, sectionId: open.id, service: service, loads: loads)
                .id(open.id)
        }
    }
}
