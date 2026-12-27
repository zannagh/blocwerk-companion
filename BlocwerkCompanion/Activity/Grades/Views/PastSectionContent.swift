import SwiftUI

/// An opened section: its piece of the map, then its boulders. A tap on a dot or a row asks how it went.
struct PastSectionContent: View {
    let model: PastBouldersModel
    let section: GymDaySection

    @State private var map: SectionMapModel
    @State private var asked: GymDayBoulder?

    init(model: PastBouldersModel, section: GymDaySection) {
        self.model = model
        self.section = section
        _map = State(initialValue: SectionMapModel(gymId: model.gymId, sectionId: section.id, service: model.service))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            SectionMapView(model: map, section: onMap, shown: onMap.boulders, opens: false) { id in
                if let boulder = section.boulders.first(where: { $0.id == id }) {
                    ask(boulder)
                }
            }
            ForEach(section.boulders) { boulder in
                PastBoulderRow(boulder: boulder, picked: model.picks.type(of: boulder.id)) { ask(boulder) }
            }
        }
        .task { await map.load(for: onMap) }
        .confirmationDialog(
            asked?.name ?? "", isPresented: Binding(get: { asked != nil }, set: { if !$0 { asked = nil } }),
            titleVisibility: .visible, presenting: asked
        ) { boulder in
            ForEach([AscentType.flash, .send, .attempt], id: \.self) { type in
                Button(type.rawValue) { model.picks.set(boulder, type) }
            }
            if model.picks.type(of: boulder.id) != nil {
                Button("Remove", role: .destructive) { model.picks.remove(boulder.id) }
            }
        }
    }

    /// The dots show this day's result only: what is picked, else what was logged before.
    private var onMap: SectionBoulders {
        SectionBoulders(
            id: section.id, name: section.name, isClosed: false, hasArchive: false,
            boulders: section.boulders.map { $0.onMap(best: model.picks.type(of: $0.id) ?? $0.loggedThatDay) })
    }

    private func ask(_ boulder: GymDayBoulder) {
        if !PastPicks.isDone(boulder) {
            asked = boulder
        }
    }
}
