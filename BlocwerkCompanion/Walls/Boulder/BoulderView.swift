import SwiftUI

/// A boulder's page, read-only, in the web page's order: name, grade and badges; the rule banners; the photo with the
/// boulder's holds; the rule chips; the reader's marks; rating and ascents; comments; variants; styles.
/// A read-only reader (the demo wall) writes nothing: a signed-out visitor's buttons only ask for an account.
struct BoulderView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(MarkQueue.self) private var queue
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallGates) private var gates
    @Environment(TabBarState.self) private var bar: TabBarState?
    @State private var toast: String?
    /// The boulder's `boulder-meta` entry: who may edit it, its creator and setters; nil when the instance did not say.
    @State private var meta: BoulderMeta?
    /// The reader administers the wall: they may delete anyone's comment or clip here.
    @State private var isWallAdmin = false
    /// A disputed grade may be marked: not to a read-only guest, and not before the reader's role is read.
    @State private var showsMarks = false
    @State private var model: BoulderViewModel
    @State private var activity: ActivityLogModel
    @State private var votes: GradeVotesModel
    @State private var discussion: GradeDiscussionModel

    init(wallId: UUID, boulderId: UUID) {
        _model = State(initialValue: BoulderViewModel(wallId: wallId, boulderId: boulderId))
        _activity = State(initialValue: ActivityLogModel(wallId: wallId, boulderId: boulderId, pageSize: 5))
        let path = BoulderPlace.wall(wallId).path(of: boulderId)
        _votes = State(initialValue: GradeVotesModel(boulder: path))
        _discussion = State(initialValue: GradeDiscussionModel(boulder: path))
    }

    var body: some View {
        BWPage {
            switch model.state {
            case .loading:
                BWLoadingText()
            case .failed(let message):
                BWEmptyState(title: "This boulder is not available", message: message)
                WebPageCard(path: WallRoute.boulder(wallId: model.wallId, boulderId: model.boulderId).webPath)
            case .loaded:
                if let data = model.data, WallUpdateMode.hides(data.wall, readerId: readerId) {
                    WallMaintenanceNotice(name: data.wall.name)
                } else if let data = model.data, let boulder = model.boulder, let holds = model.holds, let grid = model.grid {
                    loaded(boulder, data: data, holds: holds, grid: grid)
                }
            }
        }
        .defaultScrollAnchor(DebugLaunch.pageAnchor)
        .bwTopBar()
        .bwToast($toast)
        .movesClimbs { await readActivity() }
        .visitorPill(onWall: source is PublicWallDataSource)
        .moderationPresenter()
        .modifier(RemembersBoulder(route: .boulder(wallId: model.wallId, boulderId: model.boulderId), isThere: model.isThere))
        .task(id: votesKey) {
            if votesKey != nil {
                await votes.load(voteService)
                await discussion.load(discussionService, after: votes)
            }
        }
        .task(id: model.wallId) {
            let facts = await source?.facts(model.wallId)
            isWallAdmin = gates.isAdmin(facts?.isAdmin == true)
            showsMarks = facts?.isGuest == false
        }
        .liveWall(model.wallId, isLoaded: model.data != nil, cursor: model.data?.cursor) {
            let started = Date.now
            async let rows: Void = readActivity()
            await model.load(from: source)
            await rows
            if model.state == .loaded, model.data?.savedAt == nil {
                queue.settled(model.wallId, readStartedAt: started)
            }
            if let source {
                meta = BoulderMetas.cached(model.wallId, in: source)?[model.boulderId]
            }
            await readMeta()
        }
    }

    @ViewBuilder
    private func loaded(
        _ boulder: BouldersDocumentBoulder, data: WallData, holds: BoulderHolds, grid: WallPanelGrid
    ) -> some View {
        let pending = queue.overlay(for: boulder.id)
        let mine = data.mine.applying(pending)
        BoulderHeader(boulder: boulder, mine: mine, wallId: model.wallId, meta: meta, marks: marks(boulder, data: data))
        if let savedAt = data.savedAt {
            OfflineNotice(savedAt: savedAt)
        }
        BoulderNotices(boulder: boulder, holds: holds)
        if gates.showsBoulderActionsSection {
            BoulderActionsSection(
                boulder: boulder, wallId: model.wallId, canEdit: canEdit,
                review: BoulderReviewState(meta: meta, isHistoric: boulder.isHistoric, isArchived: boulder.isArchived),
                inBetween: data.wall.inBetweenGrades == true, offersProposal: votes.isMissing
            ) {
                await model.load(from: source)
                await readMeta()
            }
        }
        BoulderPhotoSection(
            wallId: model.wallId, boulder: boulder, holds: holds, grid: grid, start: model.start,
            needsReview: meta?.needsReview == true, wallGeneration: data.wall.generation)
        View3DLink(wallId: model.wallId, boulderId: boulder.id)
        if gates.showsClimberActions {
            actions(boulder, data: data, mine: mine, pending: pending)
            BetaVideosSection(place: .wall(model.wallId), boulderId: boulder.id, isWallAdmin: isWallAdmin)
        } else {
            BoulderReadOnlyActions(boulder: boulder)
        }
        lower(boulder, data: data, holds: holds, pending: pending)
    }

    /// Below the climber's actions: comments, variants, tags, hold products, and the activity.
    @ViewBuilder
    private func lower(
        _ boulder: BouldersDocumentBoulder, data: WallData, holds: BoulderHolds, pending: [QueuedMark]
    ) -> some View {
        if let visitorSource = source as? PublicWallDataSource {
            PublicVisitorSections(boulderId: boulder.id, isDraft: boulder.isDraft, source: visitorSource)
        } else {
            BoulderComments(
                place: .wall(model.wallId), comments: model.comments, isSaved: data.comments != nil, pending: pending,
                waitingForRules: queue.parkedForTerms,
                post: gates.acceptsComments(isDraft: boulder.isDraft)
                    ? { enqueue(.addComment(text: $0, requestId: UUID()), on: boulder) } : nil,
                readerId: readerId, delete: { enqueue(.deleteComment(id: $0.id), on: boulder) },
                refusal: queue.refusals.first { $0.boulderId == boulder.id && $0.kind == QueuedRefusal.commentKind }?.message,
                isWallAdmin: isWallAdmin, reload: { await model.load(from: source) }, isDraft: boulder.isDraft)
        }
        BoulderVariantsCard(wallId: model.wallId, family: model.family, parentId: model.parentId)
        variantLinks(boulder)
        BoulderTagsCard(
            boulder: boulder, wallId: model.wallId,
            holds: Dictionary((data.holds?.holds ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first }),
            styles: data.styleCatalog, holdTypes: data.holdTypeCatalog, canEdit: canEdit
        ) { await model.load(from: source) }
        BoulderHoldProductsCard(rows: HoldProductRow.rows(holdIds: holds.ids, holds: data.holds), wallId: model.wallId)
        if gates.showsBoulderActivity {
            let own = queue.activityOverlay(for: boulder.id)
            BoulderActivityCard(
                model: activity, reader: account, queued: QueuedGo.goes(in: own, waiting: queue.pending(for: boulder.id), reader: readerId),
                deleted: QueuedGo.deletedAttempts(in: own), takeBack: takeBack,
                delete: { enqueue(.deleteAttempt(id: $0), on: boulder) })
        }
        if !(source is PublicWallDataSource) {
            BoulderReportRow(
                target: ReportTarget(kind: .boulder, targetId: boulder.id, wallId: model.wallId),
                creator: meta.map { BoulderCreator(id: $0.createdByUserId) })
        }
    }

    /// Add Variant, and Mark Variant for who may edit a boulder that is on the wall, as on the web.
    @ViewBuilder
    private func variantLinks(_ boulder: BouldersDocumentBoulder) -> some View {
        switch gates.variantLink(isDraft: boulder.isDraft) {
        case .signIn:
            SignInPrompt(action: "add variants")
        case .add:
            NavigationLink(value: WallRoute.newBoulder(wallId: model.wallId, variantOf: boulder.id)) {
                Label("Add Variant", systemImage: "plus.square.on.square")
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        case .none:
            EmptyView()
        }
        let marksVariant = gates.offersMarkVariant(
            said: meta?.canEdit, isDraft: boulder.isDraft, isArchived: boulder.isArchived, isHistoric: boulder.isHistoric)
        if marksVariant {
            NavigationLink(value: WallRoute.markVariants(wallId: model.wallId, boulderId: boulder.id)) {
                Label("Mark Variant", systemImage: "link")
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }

    /// The web page's middle: the attempt bar, the rules, the marks, the log and the rating. A draft cannot be
    /// climbed, so it has no attempt bar.
    @ViewBuilder
    private func actions(
        _ boulder: BouldersDocumentBoulder, data: WallData, mine: MineMarks, pending: [QueuedMark]
    ) -> some View {
        if !boulder.isDraft {
            let target = bar?.logging.target(wallId: model.wallId, boulderId: boulder.id)
            if let target {
                PastTickLine(target: target)
            }
            CircuitAttemptBar(grade: boulder.grade, lapGrades: boulder.lapGrades) { type, laps in
                enqueue(
                    .logAttempt(type: type, requestId: UUID(), at: .now, laps: laps, pastSessionId: target?.sessionId),
                    on: boulder)
                toast = "\(type.rawValue) logged"
            }
            TodaysProjectButton(wallId: model.wallId, boulder: boulder)
        }
        BoulderRuleChips(boulder: boulder, marks: marks(boulder, data: data))
        // Votes are not queued: a saved page has none, so that no button is dead.
        if !boulder.isDraft && data.savedAt == nil {
            GradeVoteCard(model: votes, inBetween: data.wall.inBetweenGrades == true, showsMarks: showsMarks) {
                await model.load(from: source)
                await discussion.load(discussionService, after: votes)
            }
            GradeDiscussionCard(model: discussion, place: .wall(model.wallId), leading: leading)
        }
        if !boulder.isDraft {
            BackdateCard(grade: boulder.grade, lapGrades: boulder.lapGrades) { type, at, laps in
                enqueue(.logAttempt(type: type, requestId: UUID(), at: at, laps: laps), on: boulder)
                toast = "Logged \(type.rawValue) at \(ActivityFormat.formatted(at, "MMM d, HH:mm"))"
            }
        }
        MarkToggles(
            isProject: mine.isProject(boulder.id), isFavourite: mine.isFavourite(boulder.id),
            setProject: { enqueue(.setProject($0), on: boulder) },
            setFavourite: { enqueue(.setFavorite($0), on: boulder) })
        BoulderMineCard(boulderId: boulder.id, mine: mine)
        BoulderRatingCard(stats: boulder.stats) {
            RatingPicker(stars: queue.rating(for: boulder.id, mine: mine)) { enqueue(.setRating(stars: $0), on: boulder) }
        }
        QueueStatus(
            waiting: queue.pending(for: boulder.id).count,
            failure: queue.refusals.first { $0.boulderId == boulder.id }?.message)
    }

    /// The votes are read again after the wall changed (the feed) and after a go of this boulder was sent or deleted;
    /// nil where there are none to read.
    private var votesKey: String? {
        guard gates.showsClimberActions, let source, let data = model.data, data.savedAt == nil,
              let boulder = model.boulder, !boulder.isDraft
        else {
            return nil
        }
        let go = queue.recentlyApplied.last { $0.mark.boulderId == boulder.id && $0.mark.action.changesActivity }
        return "\(source.serviceIdentity)|\(data.cursor ?? "")|\(go?.mark.id.uuidString ?? "")"
    }

    /// From the vote answer, so also with an instance that does not list the disputes; none on a saved page.
    private func marks(_ boulder: BouldersDocumentBoulder, data: WallData) -> GradeMarks {
        guard showsMarks, data.savedAt == nil, gates.showsClimberActions else {
            return GradeMarks()
        }
        return GradeMarks(boulderId: boulder.id, blocks: votes.blocks, inBetween: data.wall.inBetweenGrades == true)
    }

    /// The grade most people gave instead of the set one, while it is disputed.
    private var leading: String? {
        votes.blocks.first { $0.leading != nil }?.leading?.label
    }

    private var discussionService: (any GradeDiscussionService)? {
        source.map(GradeDiscussionServices.service(for:))
    }

    private var voteService: (any GradeVoteService)? {
        source.map(GradeVoteServices.service(for:))
    }

    /// A read-only reader edits nothing, whatever the instance said.
    private var canEdit: Bool? {
        gates.canEdit(meta?.canEdit)
    }

    private var readerId: UUID? {
        account?.id
    }

    /// The signed-in reader; nil for a visitor of a public wall.
    private var account: Account? {
        guard !(source is PublicWallDataSource), case .signedIn(let account?) = auth.state else {
            return nil
        }
        return account
    }

    private func readMeta() async {
        if let source {
            meta = await BoulderMetas.refresh(model.wallId, in: source)?[model.boulderId]
        }
    }

    private func readActivity() async {
        if gates.showsBoulderActivity {
            activity.queue = queue
            await activity.refresh(from: source.map(ActivityLogs.service(for:)))
        }
    }

    /// Takes a waiting go out of the queue again.
    private func takeBack(_ go: QueuedGo) {
        if !queue.cancel(go.id) {
            toast = "Already sending. Delete it once it is logged."
        }
    }

    private func enqueue(_ action: MarkAction, on boulder: BouldersDocumentBoulder) {
        queue.add(QueuedMark(wallId: model.wallId, boulderId: boulder.id, action: action))
        if action.offersNotifications {
            PushCenter.shared.noteMeaningfulAction()
        }
    }
}
