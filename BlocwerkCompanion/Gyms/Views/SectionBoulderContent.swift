import SwiftUI

/// What `SectionBoulderPage` shows once it knows where to read, in the web page's order.
struct SectionBoulderContent: View {
    private let gymId: UUID
    private let place: BoulderPlace
    private let boulderId: UUID
    private let route: WallRoute
    private let service: any GymService
    @State private var model: SectionBoulderModel
    @State private var votes: GradeVotesModel
    @State private var discussion: GradeDiscussionModel
    @State private var actions: SectionBoulderActionsModel
    @State private var styles: SectionStylesModel
    @State private var toast: String?
    /// Counts the pulls to refresh, which read the beta videos and whether the reader may bar again too.
    @State private var pulls = 0

    @Environment(MarkQueue.self) private var queue
    @Environment(AuthStore.self) private var auth
    @Environment(WallLiveCenter.self) private var live
    @Environment(WallNavigator.self) private var navigator
    @Environment(TabBarState.self) private var bar: TabBarState?
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?
    @Environment(\.wallDataSource) private var source

    init(gymId: UUID, sectionId: UUID, boulderId: UUID, service: any GymService) {
        self.gymId = gymId
        place = .section(gymId: gymId, sectionId: sectionId)
        self.boulderId = boulderId
        self.service = service
        route = .sectionBoulder(gymId: gymId, sectionId: sectionId, boulderId: boulderId)
        _model = State(initialValue: SectionBoulderModel(gymId: gymId, boulderId: boulderId, service: service))
        _actions = State(initialValue: SectionBoulderActionsModel(gymId: gymId, boulderId: boulderId, service: service))
        _styles = State(initialValue: SectionStylesModel(gymId: gymId, boulderId: boulderId, service: service))
        _votes = State(initialValue: GradeVotesModel(boulder: place.path(of: boulderId), offersTakeBack: true))
        _discussion = State(initialValue: GradeDiscussionModel(boulder: place.path(of: boulderId)))
    }

    var body: some View {
        BWPage {
            if let boulder = model.detail {
                loaded(boulder)
            } else if model.isMissing {
                SectionBoulderMissing(webPath: route.webPath)
            } else if let error = model.error {
                BWEmptyState(title: "This boulder is not available", message: error) {
                    Button("Try again") { Task { await reload() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
        .bwTopBar()
        .bwToast($toast)
        .movesClimbs { await reload() }
        .refreshable { await readAgain() }
        .modifier(RemembersBoulder(route: route, isThere: model.isThere))
        .modifier(GymBarOffer(gymId: gymId, service: service, mayModerate: model.detail?.mayModerate == true, reads: pulls))
        // Opened again by a link while it is in front.
        .onChange(of: navigator.openings) { Task { await readAgain() } }
        .modifier(LiveSectionModifier(sectionId: place.wallId))
        // The feed raises the revision, and so does the queue when a write of this section was applied.
        .task(id: live.revision(of: place.wallId)) { await reload() }
        .onReceive(NotificationCenter.default.publisher(for: .termsAgreed)) { _ in
            Task { await reload() }
        }
    }

    @ViewBuilder
    private func loaded(_ boulder: SectionBoulderDetail) -> some View {
        SectionBoulderHead(
            boulder: boulder, note: SectionBoulderNote.of(boulder, mustAgreeToTerms: auth.mustAgreeToTerms),
            marks: GradeMarks(boulderId: boulderId, blocks: votes.blocks, inBetween: inBetween))
        if let until = model.upUntil {
            Text("Up until \(SettingPlanWords.day(until))").bwFont(.button).foregroundStyle(.bwTextHeading)
        }
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        SectionBoulderActions(boulder: boulder, model: actions)
        marks(boulder)
        if boulder.mayTakePart, !boulder.isTakenDown, let hint = boulder.shownAs.hint {
            Text(hint).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        comments(boulder)
        BetaVideosSection(
            place: place, boulderId: boulderId, isWallAdmin: boulder.mayModerate, mayAdd: boulder.mayTakePart,
            reload: live.revision(of: place.wallId) + pulls)
    }

    @ViewBuilder
    private func marks(_ boulder: SectionBoulderDetail) -> some View {
        if boulder.mayTakePart {
            let target = bar?.logging.target(gymId: gymId, boulderId: boulderId)
            if let target {
                PastTickLine(target: target)
            }
            AttemptBar { type in
                enqueue(.logAttempt(type: type, requestId: UUID(), at: .now, laps: nil, pastSessionId: target?.sessionId))
                toast = "\(type.rawValue) logged"
            }
        }
        GradeVoteCard(
            model: votes, inBetween: inBetween, showsMarks: true,
            gym: GymVoteContext(offered: boulder.levels ?? [], boulder: boulder.level)
        ) { await reload() }
        GradeDiscussionCard(
            model: discussion, place: place, leading: votes.blocks.first { $0.leading != nil }?.leading?.label)
        if styles.shows(boulder) {
            SectionStylesCard(
                detail: boulder, model: styles, take: { model.take($0) }, takeHidden: { model.take($0) },
                changed: { live.bump(place.wallId) })
        }
        SectionBoulderStars(boulder: boulder, stars: stars(boulder)) { enqueue(.setRating(stars: $0)) }
        QueueStatus(
            waiting: queue.pending(for: boulderId).count,
            failure: queue.refusals.first { $0.boulderId == boulderId }?.message)
        SectionBoulderLogList(
            rows: SectionLogRow.rows(
                logs: boulder.logs, overlay: queue.activityOverlay(for: boulderId), waiting: queue.pending(for: boulderId),
                reader: readerId),
            takeBack: takeBack, delete: { enqueue(.deleteAttempt(id: $0)) })
    }

    private func comments(_ boulder: SectionBoulderDetail) -> some View {
        BoulderComments(
            place: place, comments: model.comments ?? [], isSaved: model.comments != nil,
            pending: queue.overlay(for: boulderId), waitingForRules: queue.parkedForTerms,
            post: boulder.mayTakePart ? { enqueue(.addComment(text: $0, requestId: UUID())) } : nil,
            readerId: readerId, delete: { enqueue(.deleteComment(id: $0.id)) },
            refusal: queue.refusals.first { $0.boulderId == boulderId && $0.kind == QueuedRefusal.commentKind }?.message,
            isWallAdmin: boulder.mayModerate, reload: { await reload() })
    }

    /// The reader's stars: the last ones waiting or just applied, else the instance's.
    private func stars(_ boulder: SectionBoulderDetail) -> Int? {
        for mark in queue.overlay(for: boulderId).reversed() {
            if case .setRating(let stars) = mark.action {
                return stars
            }
        }
        return boulder.rating.mine
    }

    /// Every section takes grades in between, on a server new enough to; whole grades until it has said so.
    private var inBetween: Bool {
        contract?.served?.takesInBetweenGradesInGyms == true
    }

    private var readerId: UUID? {
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    private func readAgain() async {
        await reload()
        pulls += 1
    }

    private func reload() async {
        let started = Date.now
        let read = await model.load()
        guard read != .nothing else {
            return
        }
        // The logs come with the boulder; a comment sent before is only in the comments.
        queue.listed(boulderId, readStartedAt: started)
        if read == .all {
            queue.settled(place.wallId, readStartedAt: started)
        }
        // A go that was sent or deleted changes who may vote.
        await votes.load(source.map(GradeVoteServices.service(for:)))
        await discussion.load(source.map(GradeDiscussionServices.service(for:)), after: votes)
        await model.readUntil()
    }

    /// Takes a waiting go out of the queue again.
    private func takeBack(_ id: UUID) {
        if !queue.cancel(id) {
            toast = "Already sending. Delete it once it is logged."
        }
    }

    private func enqueue(_ action: MarkAction) {
        queue.add(QueuedMark(wallId: place.wallId, boulderId: boulderId, action: action))
        if action.offersNotifications {
            PushCenter.shared.noteMeaningfulAction()
        }
    }
}
