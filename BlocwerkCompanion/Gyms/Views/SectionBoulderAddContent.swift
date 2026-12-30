import SwiftUI

/// Colour, grade, add, and the next one. The question about the same boulder and what went wrong stand with the button.
struct SectionBoulderAddContent: View {
    /// More would push the button off the screen.
    private static let similarShown = 2
    private static let top = "add-top"

    private let sectionId: UUID
    @State private var model: SectionBoulderAddModel
    @State private var spot: SectionSpotModel
    @State private var toast: String?

    @Environment(WallLiveCenter.self) private var live
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?
    @Environment(\.gradeReader) private var reader

    init(gymId: UUID, sectionId: UUID, usesFont: Bool, service: any GymService) {
        self.sectionId = sectionId
        _model = State(initialValue: SectionBoulderAddModel(
            gymId: gymId, sectionId: sectionId, usesFont: usesFont, service: service))
        _spot = State(initialValue: SectionSpotModel(gymId: gymId, sectionId: sectionId, service: service))
    }

    var body: some View {
        ScrollViewReader { proxy in
            BWPage {
                BWPageTitle("Add boulders").id(Self.top)
                if let section = model.section {
                    if section.mayAdd == true {
                        form(section) { withAnimation { proxy.scrollTo(Self.top, anchor: .top) } }
                    } else {
                        BWNotice(text: "You can't add boulders to this section.")
                    }
                } else if model.isMissing {
                    BWEmptyState(message: "Section not found.")
                } else if let error = model.loadError {
                    BWEmptyState(title: "The section is not available", message: error) {
                        Button("Try again") { Task { await model.load() } }
                            .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    }
                } else {
                    BWLoadingText()
                }
            }
        }
        .bwTopBar()
        .bwToast($toast)
        .task(id: takesPlaces) {
            await model.load()
            await readMap()
        }
        .onChange(of: model.form.color) { look() }
        .onChange(of: model.form.grade.grade) { look() }
        .onChange(of: model.form.levelId) { look() }
        .onChange(of: model.error) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error).post()
                // It may be that the map was drawn anew meanwhile.
                Task { await readMap() }
            }
        }
    }

    @ViewBuilder
    private func form(_ section: SectionBoulders, toTop: @escaping () -> Void) -> some View {
        Text("\(section.name): pick the colour and the \(model.form.levels == nil ? "grade" : "level"), add it, and go on with the next one.")
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
        SectionBoulderFields(form: $model.form, dayIsKnown: model.dayIsKnown, spot: takesPlaces ? spot : nil, added: model.added)
            .disabled(model.isBusy)
        if !model.similar.isEmpty {
            similar
        }
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        Button(model.isBusy ? "Adding..." : model.similar.isEmpty ? "Add boulder" : "It's another one, add it") {
            Task { await add(toTop) }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(model.isBusy || !model.form.isComplete)
        if !model.added.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Added just now: \(model.added.count)")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                ForEach(model.added) { SectionBoulderRow(boulder: $0) }
            }
        }
    }

    private var similar: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Is it one of these? They have the same colour and about the same grade.")
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            ForEach(model.similar.prefix(Self.similarShown)) { SectionBoulderRow(boulder: $0) }
            if model.similar.count > Self.similarShown {
                Text("And \(model.similar.count - Self.similarShown) more.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }

    private var takesPlaces: Bool { GymServices.takesPlaces(contract?.served) }

    private func readMap() async {
        if takesPlaces, let section = model.section, section.mayAdd == true {
            await spot.load(for: section)
        }
    }

    private func look() {
        Task { await model.look() }
    }

    private func add(_ toTop: () -> Void) async {
        guard let boulder = await model.add() else {
            return
        }
        let grade = reader.shown(grade: boulder.grade, level: boulder.level)
            .map { reader.level(boulder.level) == nil ? ", \($0)" : ", level \($0)" } ?? ""
        toast = "Added: \(boulder.name)\(grade)"
        // The section's page behind this one reads itself again.
        live.bump(sectionId)
        // What could not be saved stands by the button.
        if model.error == nil {
            toTop()
        }
    }
}
