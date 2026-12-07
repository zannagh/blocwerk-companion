import SwiftUI

/// The wall page's boulder list, as the web's: the heading with its count, then the browser's cards (All, By Hold
/// Type, By Style, own lists), and once a card is chosen its bar, the filter card, the rows and the archive.
struct WallBoulderSection: View {
    @Bindable var model: WallViewModel
    @Environment(MarkQueue.self) private var queue
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallDataSource) private var source
    @State private var notice: String?
    @State private var isArchiveOpen = DebugLaunch.archiveOpen

    var body: some View {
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
            if hasHolds {
                NavigationLink(value: WallRoute.newBoulder(wallId: model.wallId, variantOf: nil)) {
                    Label("New", systemImage: "plus")
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .accessibilityLabel("New boulder")
            }
        }
        .task(id: readerId) { model.readerId = readerId }
        ForEach(waitingCreates, id: \.id) { draft in
            PendingBoulderRow(name: draft.name, grade: draft.grade)
        }
        if let data = model.data {
            if data.visibleBoulders.isEmpty || data.boulders == nil {
                rows(data)
            } else if case .list = model.browse {
                BoulderBrowseBar(browse: $model.browse)
                BoulderFilterCard(filter: $model.filter, showsMine: data.hasMarks, showsMeta: model.meta != nil)
                rows(data)
            } else {
                BoulderBrowseBar(browse: $model.browse)
                BoulderBrowserView(browse: $model.browse, counts: model.browseCounts)
            }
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
            VStack(spacing: BWSpace.m) {
                ForEach(model.list.active) { link(for: $0, data: data) }
            }
            if !model.list.archived.isEmpty {
                DisclosureGroup("Archive (\(model.list.archived.count))", isExpanded: $isArchiveOpen) {
                    VStack(spacing: BWSpace.m) {
                        ForEach(model.list.archived) { link(for: $0, data: data) }
                    }
                    .padding(.top, BWSpace.m)
                }
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .bwToast($notice)
            }
        }
    }

    /// The signed-in reader, for "Created by me".
    private var readerId: UUID? {
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    private var hasHolds: Bool {
        (model.holdCount ?? 0) > 0
    }

    private func link(for boulder: BouldersDocumentBoulder, data: WallData) -> some View {
        BoulderRow(
            boulder: boulder, route: .boulder(wallId: model.wallId, boulderId: boulder.id),
            family: model.families[boulder.id], mine: data.mine,
            needsReview: model.meta?[boulder.id]?.needsReview == true,
            restore: boulder.isArchived && model.meta?[boulder.id]?.canEdit == true ? { restore(boulder) } : nil)
    }

    /// Restore on an archived card, as the web's: out of the archive, the wall read again, a toast either way.
    private func restore(_ boulder: BouldersDocumentBoulder) {
        guard let source else {
            notice = "Restore failed: \(BoulderActionError.notAvailable.errorDescription ?? "")"
            return
        }
        Task {
            do {
                try await BoulderActionServices.service(for: source).setArchived(model.wallId, boulderId: boulder.id, archived: false)
                await model.load(from: source)
                notice = "\"\(boulder.name)\" restored"
            } catch {
                let reason = (error as? LocalizedError)?.errorDescription ?? BoulderActionError.offline.errorDescription ?? ""
                notice = "Restore failed: \(reason)"
            }
        }
    }

    /// Boulders created on this iPhone that are not in the documents yet: waiting to be sent, or just applied and
    /// not read back.
    private var waitingCreates: [BoulderDraft] {
        let known = Set(model.data?.visibleBoulders.map(\.id) ?? [])
        let marks = queue.recentlyApplied.map(\.mark) + queue.entries
        return marks.compactMap { mark in
            if mark.wallId == model.wallId, case .createBoulder(let draft, _) = mark.action, !known.contains(draft.id) {
                return draft
            }
            return nil
        }
    }
}
