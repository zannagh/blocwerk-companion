import SwiftUI

/// What `SectionPage` shows once it knows where to read.
struct SectionContent: View {
    private let gymId: UUID
    private let sectionId: UUID
    private let isArchive: Bool
    @State private var model: SectionPageModel
    @State private var manage: SectionManageModel

    @Environment(\.prefersFontGrades) private var prefersFont
    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances
    @Environment(WallLiveCenter.self) private var live
    @Environment(WallNavigator.self) private var navigator

    init(gymId: UUID, sectionId: UUID, isArchive: Bool, service: any GymService) {
        self.gymId = gymId
        self.sectionId = sectionId
        self.isArchive = isArchive
        _model = State(initialValue: SectionPageModel(
            gymId: gymId, sectionId: sectionId, isArchive: isArchive, service: service))
        _manage = State(initialValue: SectionManageModel(gymId: gymId, sectionId: sectionId, service: service))
    }

    var body: some View {
        BWPage {
            if let section = model.section {
                head(section)
                if let error = model.error {
                    BWNotice(text: error, kind: .danger)
                }
                if section.mayAdd == true, !isArchive {
                    NavigationLink("Add boulders", value: WallRoute.addSectionBoulders(gymId: gymId, sectionId: sectionId))
                        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                }
                boulders(section)
                foot(section)
            } else if model.isMissing {
                BWPageTitle("Section")
                BWEmptyState(message: "Section not found.")
            } else if let error = model.error {
                BWEmptyState(title: "The section is not available", message: error) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .refreshable { await model.load() }
        // A log sent from a boulder's page shows in the list behind it.
        .task(id: live.revision(of: sectionId)) { await model.load() }
        // Opened again by a link while it is in front.
        .onChange(of: navigator.openings) { Task { await model.load() } }
    }

    @ViewBuilder
    private func head(_ section: SectionBoulders) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            BWPageTitle(isArchive ? "Archive of \(section.name)" : section.name)
            if !section.boulders.isEmpty {
                Text(SectionSet.count(section.boulders.count)).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
        }
        if section.isClosed {
            BWNotice(text: "This section is closed." + (section.boulders.isEmpty ? "" : " Its boulders stay here to look at."))
        }
    }

    @ViewBuilder
    private func boulders(_ section: SectionBoulders) -> some View {
        let shown = model.filter.matches(in: section.boulders, usesFont: prefersFont)
        if section.boulders.count > 1 {
            SectionFilterCard(boulders: section.boulders, filter: Bindable(model).filter)
        }
        if section.boulders.isEmpty {
            BWEmptyState(message: isArchive ? "Nothing in the archive yet." : "No boulders here right now.")
        } else if shown.isEmpty {
            BWEmptyState(message: "No boulder matches.")
        }
        ForEach(SectionSet.sets(of: shown)) { set in
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text(set.day.map { "Set \(SectionSet.text($0))" } ?? "No date")
                    .bwFont(.overline)
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(set.boulders) { row($0) }
            }
        }
    }

    @ViewBuilder
    private func row(_ boulder: SectionBoulder) -> some View {
        if model.opensBoulders {
            NavigationLink(value: WallRoute.sectionBoulder(gymId: gymId, sectionId: sectionId, boulderId: boulder.id)) {
                SectionBoulderRow(boulder: boulder, opens: true, marks: model.marks)
            }
            .buttonStyle(.plain)
        } else {
            SectionBoulderRow(boulder: boulder, marks: model.marks)
        }
    }

    @ViewBuilder
    private func foot(_ section: SectionBoulders) -> some View {
        if section.hasArchive, !isArchive {
            NavigationLink(value: WallRoute.gymSection(gymId: gymId, sectionId: sectionId, isArchive: true)) {
                Text("Boulders that stood here before")
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        if section.mayManage == true, !isArchive {
            SectionManageCard(section: section, model: manage)
        }
        let path = WallRoute.gymSection(gymId: gymId, sectionId: sectionId, isArchive: isArchive).webPath
        if !model.opensBoulders, !section.boulders.isEmpty, let url = instances.pageURL(path) {
            Button("Log or comment on the web") { openURL(url) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .accessibilityHint("Opens the browser")
        }
    }
}
