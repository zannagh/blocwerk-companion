import SwiftUI

/// The wall page's boulder list, as the web's: the heading with its count, then the browser's cards (All, By Hold
/// Type, By Style, own lists), and once a card is chosen its bar, the filter card, the rows and the archive. A level
/// below the cards goes back up by its bar's back link, the left-edge swipe (`WallsBackStep`) or VoiceOver's escape,
/// as the browser's back does on the web.
struct WallBoulderSection: View {
    @Bindable var model: WallViewModel
    @Environment(MarkQueue.self) private var queue
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallDataSource) private var source
    @Environment(\.wallGates) private var gates
    @Environment(\.prefersFontGrades) private var usesFont
    @State private var isArchiveOpen = DebugLaunch.archiveOpen

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
            Text("Boulders")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Text("\(model.list.active.count)")
                .bwFont(.chip)
                .foregroundStyle(.bwTextSecondary)
                .padding(.horizontal, BWSpace.m)
                .padding(.vertical, BWSpace.xxs)
                .background(.bwBgSurfaceAlt, in: .capsule)
            Spacer(minLength: 0)
            // As on the web, a boulder needs holds to be made of.
            if gates.offersNewBoulder(hasHolds: hasHolds) {
                NavigationLink(value: WallRoute.newBoulder(wallId: model.wallId, variantOf: nil)) {
                    Label("New", systemImage: "plus")
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .accessibilityLabel("New boulder")
            }
        }
        .task(id: readerId) { model.readerId = readerId }
        ForEach(waitingCreates, id: \.id) { draft in
            PendingBoulderRow(name: draft.name, grade: LapGrades.label(draft.grade, lapGrades: draft.lapGrades))
        }
        if let data = model.data {
            if data.visibleBoulders.isEmpty || data.boulders == nil {
                rows(data)
            } else if case .list = model.browse {
                level {
                    BoulderBrowseBar(browse: model.browse, goUp: goUp)
                    BoulderFilterCard(filter: $model.filter, showsMine: data.hasMarks, showsMeta: model.meta != nil)
                    rows(data)
                }
            } else if model.browse.up != nil {
                level {
                    BoulderBrowseBar(browse: model.browse, goUp: goUp)
                    browser(data)
                }
            } else {
                browser(data)
            }
        }
    }

    /// A level below the cards: VoiceOver's escape goes up one, as the edge swipe does.
    private func level<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            content()
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) { goUp() }
    }

    private func goUp() {
        if let up = model.browse.up {
            withAnimation(.easeOut(duration: 0.15)) { model.browse = up }
        }
    }

    @ViewBuilder
    private func rows(_ data: WallData) -> some View {
        if data.boulders == nil {
            BWNotice(text: "Boulders are not available for this wall.", kind: .info)
        } else if data.visibleBoulders.isEmpty {
            BWEmptyState(message: hasHolds ? "No boulders yet. Create your first boulder!" : "No boulders yet. Add holds to the wall first.")
        } else if model.list.active.isEmpty && model.list.archived.isEmpty {
            BWEmptyState(
                message: model.filter.search.trimmingCharacters(in: .whitespaces).isEmpty
                    ? "No boulders match your filters." : "No boulders match your search.")
        } else {
            let marks = GradeMarks(model.disputes, boulders: data.visibleBoulders, usesFont: usesFont)
            VStack(spacing: BWSpace.m) {
                ForEach(model.list.active) { link(for: $0, data: data, marks: marks) }
            }
            if !model.list.archived.isEmpty {
                DisclosureGroup("Archive (\(model.list.archived.count))", isExpanded: $isArchiveOpen) {
                    VStack(spacing: BWSpace.m) {
                        ForEach(model.list.archived) { link(for: $0, data: data, marks: marks) }
                    }
                    .padding(.top, BWSpace.m)
                }
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
            }
        }
    }

    /// The signed-in reader, for "Created by me".
    private var readerId: UUID? {
        if source is PublicWallDataSource {
            return nil
        }
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    private var hasHolds: Bool {
        (model.holdCount ?? 0) > 0
    }

    private func link(for boulder: BouldersDocumentBoulder, data: WallData, marks: GradeMarks) -> some View {
        BoulderRow(
            boulder: boulder, route: .boulder(wallId: model.wallId, boulderId: boulder.id),
            family: model.families[boulder.id], mine: data.mine,
            needsReview: model.meta?[boulder.id]?.needsReview == true,
            restore: gates.offersRestore(WallViewModel.offersRestore(boulder, meta: model.meta?[boulder.id]))
                ? { restore(boulder) } : nil,
            isRestoring: model.restoring.contains(boulder.id), marks: marks)
    }

    private func restore(_ boulder: BouldersDocumentBoulder) {
        let service = source.map(BoulderActionServices.service(for:))
        Task { await model.restore(boulder, using: service, source: source) }
    }

    /// Boulders created on this iPhone that are not in the documents yet: waiting to be sent, or just applied and
    /// not read back.
    private var waitingCreates: [BoulderDraft] {
        let known = Set(model.data?.visibleBoulders.map(\.id) ?? [])
        let marks = queue.recentlyApplied.map(\.mark).filter(queue.isOwn) + queue.own
        return marks.compactMap { mark in
            if mark.wallId == model.wallId, case .createBoulder(let draft, _) = mark.action, !known.contains(draft.id) {
                return draft
            }
            return nil
        }
    }

    private func browser(_ data: WallData) -> some View {
        BoulderBrowserView(
            browse: $model.browse, counts: model.browseCounts, styles: data.styleCatalog.offered(),
            holdTypes: data.holdTypeOptions)
    }
}
