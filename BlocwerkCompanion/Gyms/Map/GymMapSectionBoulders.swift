import SwiftUI

/// A section opened in the panel or in the list: what stands there now, read as its page reads it.
struct GymMapSectionBoulders: View {
    let model: GymMapModel
    let sectionId: UUID
    let loads: Int
    /// From the list to the map.
    let showOnMap: (() -> Void)?
    @State private var list: SectionPageModel

    @Environment(WallLiveCenter.self) private var live
    @Environment(MarkQueue.self) private var queue: MarkQueue?

    init(model: GymMapModel, sectionId: UUID, service: any GymService, loads: Int, showOnMap: (() -> Void)? = nil) {
        self.model = model
        self.sectionId = sectionId
        self.loads = loads
        self.showOnMap = showOnMap
        _list = State(initialValue: SectionPageModel(gymId: model.gymId, sectionId: sectionId, isArchive: false, service: service))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let showOnMap, model.isOpenDrawn {
                Button("Show on the map", action: showOnMap)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            if let section = list.section {
                boulders(section.boulders(with: climbs))
            } else if list.error != nil || list.isMissing {
                note("Could not read its boulders.")
            } else {
                BWLoadingText()
            }
        }
        // A log sent from a boulder's page shows here too.
        .task(id: "\(live.revision(of: sectionId)) \(loads) \(model.day?.day.text ?? "")") { await list.load(asOf: model.day) }
    }

    /// The reader's climbs that the list does not have yet: a climb shows at once, also without signal.
    private var climbs: [UUID: AscentType] {
        queue?.climbs(since: list.readAt, onPastDay: model.day != nil) ?? [:]
    }

    @ViewBuilder
    private func boulders(_ all: [SectionBoulder]) -> some View {
        // The gym's levels together with this section's: one with only the easy levels keeps none from a harder one up.
        let scale = LevelFilter.scale(LevelFilter.there(model.levels.map(Optional.some) + all.map { model.reader.level($0.level) }))
        let shown = all.filter {
            model.filter.matches(
                color: $0.holdColor, grade: $0.grade, usesFont: model.usesFont, tags: $0.tags, level: $0.level,
                levels: scale)
        }
        if all.isEmpty {
            note("No boulders here right now.")
        } else if shown.isEmpty {
            note("No boulder here matches the filter.")
        }
        if let like = model.filter.like {
            ForEach(SectionTagGroup.groups(of: shown, like: like)) { group in
                heading(group.heading)
                ForEach(group.boulders) { row($0, climbers: group.climbers(of: $0, like: like)) }
            }
        } else {
            ForEach(SectionSet.sets(of: shown)) { set in
                heading(set.day.map { "Set \(SectionSet.text($0))" } ?? "No date")
                ForEach(set.boulders) { row($0) }
            }
        }
        if shown.count < all.count {
            Button("Show all \(all.count)") { model.narrow(GymMapFilter()) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .bwFont(.overline)
            .foregroundStyle(.bwTextSecondary)
            .padding(.top, BWSpace.m)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func row(_ boulder: SectionBoulder, climbers: Int = 0) -> some View {
        if list.opensBoulders {
            NavigationLink(value: WallRoute.sectionBoulder(gymId: model.gymId, sectionId: sectionId, boulderId: boulder.id)) {
                SectionBoulderRow(boulder: boulder, opens: true, marks: list.marks, climbers: climbers)
            }
            .buttonStyle(.plain)
        } else {
            SectionBoulderRow(boulder: boulder, marks: list.marks, climbers: climbers)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
    }
}
