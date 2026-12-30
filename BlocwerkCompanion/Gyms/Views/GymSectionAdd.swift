import SwiftUI

/// Under a gym's sections, for the people who run it: the first one, and the way back to the closed ones. More are added on
/// the page with all of them (`GymManageSectionsPage`).
struct GymSectionAdd: View {
    let gym: GymPageModel
    @Bindable var model: SectionAddModel

    @Environment(\.showWallRoutes) private var showRoutes
    @State private var isAdding = false
    @State private var showsClosed = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            if let closed = model.closed {
                if !gym.sections.isEmpty {
                    EmptyView()
                } else if isAdding {
                    form
                } else {
                    Button(closed.isEmpty ? "Add your first section" : "Add a section") { isAdding = true }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
                if !closed.isEmpty {
                    list(closed)
                }
            }
        }
        // With every read of the gym's page: a section may have been closed or opened meanwhile.
        .task(id: gym.loads) { await model.load() }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Name of the section").bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
            BWInputField(title: "e.g. Slab", text: $model.name)
                .accessibilityLabel("Name of the section")
                .submitLabel(.done)
                .onSubmit(add)
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            HStack(spacing: BWSpace.m) {
                Button(model.isBusy ? "Adding..." : "Add", action: add)
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .disabled(!model.canAdd)
                Button("Cancel") {
                    model.cancel()
                    isAdding = false
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(model.isBusy)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
    }

    private func list(_ closed: [SectionName]) -> some View {
        DisclosureGroup(isExpanded: $showsClosed) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                ForEach(closed) { section in
                    NavigationLink(section.name, value: WallRoute.gymSection(gymId: gym.gymId, sectionId: section.id))
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
            .padding(.top, BWSpace.m)
        } label: {
            Text("Closed sections (\(closed.count))")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .tint(.bwTextSecondary)
    }

    /// The new section opens, where its boulders come next.
    private func add() {
        Task {
            if let added = await model.add() {
                isAdding = false
                showRoutes([.gym(gym.gymId), .gymSection(gymId: gym.gymId, sectionId: added.id)])
            }
        }
    }
}
