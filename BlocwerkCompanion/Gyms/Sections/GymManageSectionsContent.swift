import SwiftUI

/// All sections of a gym in one place: a field that adds one after the other, then the open and the closed ones. Each
/// leads to its page, where it is renamed, reset, closed and opened again.
struct GymManageSectionsContent: View {
    @State private var model: GymManageSectionsModel

    init(gymId: UUID, service: any GymService) {
        _model = State(initialValue: GymManageSectionsModel(gymId: gymId, service: service))
    }

    var body: some View {
        BWPage {
            BWPageTitle("Sections")
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            if model.isOffered, let open = model.open {
                adding
                group("Open", open.map { SectionName(id: $0.id, name: $0.name) }) { id in
                    open.first { $0.id == id }.map { SectionSet.count($0.boulderCount) }
                }
                group("Closed", model.addition.closed ?? []) { _ in nil }
            } else if model.open == nil, model.error == nil {
                BWLoadingText()
            } else if model.error == nil {
                BWEmptyState(message: "Only the people who run this gym change its sections.")
            }
        }
        .bwTopBar()
        .refreshable { await model.load() }
        // Also on the way back from a section, which may have been renamed or closed.
        .onAppear { Task { await model.load() } }
    }

    private var adding: some View {
        let addition = model.addition
        return VStack(alignment: .leading, spacing: BWSpace.m) {
            heading("Add a section")
            HStack(spacing: BWSpace.m) {
                BWInputField(title: "Name", text: Bindable(addition).name)
                    .accessibilityLabel("Name of the section")
                    .submitLabel(.done)
                    .onSubmit(add)
                Button(addition.isBusy ? "Adding..." : "Add", action: add)
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .disabled(!addition.canAdd)
            }
            if let error = addition.error {
                BWNotice(text: error, kind: .danger)
            }
            if let added = model.added {
                Text("\(added.name) is added.").bwFont(.small).foregroundStyle(.bwTextSecondary)
                NavigationLink("Add its boulders", value: WallRoute.gymSection(gymId: model.gymId, sectionId: added.id))
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
    }

    private func add() {
        Task { await model.add() }
    }

    private func heading(_ words: String) -> some View {
        Text(words).bwFont(.sectionTitle).foregroundStyle(.bwTextHeading).accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func group(_ title: String, _ sections: [SectionName], detail: @escaping (UUID) -> String?) -> some View {
        if !sections.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                heading(title).padding(.bottom, BWSpace.s)
                ForEach(sections) { section in
                    if section.id != sections.first?.id {
                        Divider()
                    }
                    NavigationLink(value: WallRoute.gymSection(gymId: model.gymId, sectionId: section.id)) {
                        row(section.name, detail(section.id))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bwCard(padding: BWSpace.xl)
        }
    }

    private func row(_ name: String, _ detail: String?) -> some View {
        HStack(spacing: BWSpace.m) {
            VStack(alignment: .leading, spacing: 0) {
                Text(name).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                if let detail {
                    Text(detail).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
        }
        .frame(minHeight: 52)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
