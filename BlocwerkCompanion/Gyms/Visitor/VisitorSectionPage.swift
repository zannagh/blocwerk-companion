import SwiftUI

/// What stands in a section, for a visitor: no filter, no archive and nothing to change.
struct VisitorSectionPage: View {
    private let gymId: UUID
    private let sectionId: UUID
    @State private var model: SectionPageModel
    @State private var map: SectionMapModel

    init(gymId: UUID, sectionId: UUID, service: any GymService) {
        self.gymId = gymId
        self.sectionId = sectionId
        _model = State(initialValue: SectionPageModel(
            gymId: gymId, sectionId: sectionId, isArchive: false, service: service))
        _map = State(initialValue: SectionMapModel(gymId: gymId, sectionId: sectionId, service: service))
    }

    var body: some View {
        BWPage {
            if let section = model.section {
                loaded(section)
            } else if model.isMissing {
                BWPageTitle("Section")
                BWEmptyState(message: "Section not found.") { SignInPrompt(action: "see more", compact: true) }
            } else if model.error != nil {
                BWEmptyState(message: VisitorGymModel.unavailable) {
                    Button("Try again") { Task { await load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        await model.load()
        await map.load(for: model.section)
    }

    @ViewBuilder
    private func loaded(_ section: SectionBoulders) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            BWPageTitle(section.name)
            if !section.boulders.isEmpty {
                Text(SectionSet.count(section.boulders.count)).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
        }
        if let next = section.nextReset {
            Text(SettingPlanWords.newOn(next)).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        }
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        SectionMapView(model: map, section: section, shown: section.boulders, opens: model.opensBoulders)
        if section.boulders.isEmpty {
            BWEmptyState(message: "No boulders here right now.")
        }
        SectionBouldersList(
            gymId: gymId, sectionId: sectionId, boulders: section.boulders, opens: model.opensBoulders)
        SignInPrompt(action: "log")
    }
}
