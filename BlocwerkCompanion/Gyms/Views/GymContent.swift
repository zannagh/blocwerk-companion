import SwiftUI

/// A gym's sections, logging by grade, the reader's climbs there, and its walls. With sections the grade pad stands folded
/// under them. Every climb belongs to a session: a grade tapped while none is open here asks for one first.
struct GymContent: View {
    private let log: any ActivityService
    private let queue: MarkQueue?
    private let gyms: any GymService
    @State private var model: GymPageModel
    /// The published map, where the gym has one.
    @State private var map: GymMapModel
    @State private var addition: SectionAddModel
    @State private var pad: GradeLogModel
    @State private var session: GymSessionModel
    @State private var asksSession = false
    /// The grade pad under the sections is unfolded.
    @State private var showsPad = false
    /// "Log a past session" was tapped: its sheet opens once the one it is on has closed.
    @State private var wantsPast = false
    @State private var pastPick: String?
    @State private var showsPast = false
    @State private var past: PastSessionModel?
    @State private var toast: String?

    @Environment(TabBarState.self) private var bar
    @Environment(WallNavigator.self) private var navigator
    @Environment(\.prefersFontGrades) private var prefersFont

    init(gymId: UUID, gyms: any GymService, log: any ActivityService, queue: MarkQueue? = nil) {
        self.log = log
        self.queue = queue
        self.gyms = gyms
        _map = State(initialValue: GymMapModel(gymId: gymId, service: gyms))
        _model = State(initialValue: GymPageModel(gymId: gymId, service: gyms, log: log, queue: queue))
        _addition = State(initialValue: SectionAddModel(gymId: gymId, service: gyms))
        _pad = State(initialValue: GradeLogModel(service: log, gymId: gymId, queue: queue))
        _session = State(initialValue: GymSessionModel(gymId: gymId, service: log))
    }

    var body: some View {
        ScrollViewReader { proxy in
            let reveal = { proxy.scrollTo(GradeLogCard.answer) }
            // One view whichever page shows, so what hangs on it is not set up twice.
            ZStack {
                if map.isShown, map.hasRead, model.hasReadSections, !model.lacksSections, let gym = model.gym {
                    mapPage(of: gym, reveal: reveal)
                } else {
                    BWPage { page(reveal: reveal) }
                }
            }
        }
        .bwTopBar()
        .refreshable { await load() }
        .task { await load() }
        // Opened again by a link while it is in front.
        .onChange(of: navigator.openings) { Task { await load() } }
        // A section added or closed shows on the map too.
        .onChange(of: model.sections) { map.sections = model.sections }
        .onChange(of: prefersFont, initial: true) { map.usesFont = prefersFont }
        .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in
            Task { await model.readClimbs() }
        }
        // Asked by the tap on a grade alone: a session that ends while one is picked takes the pick along.
        .onChange(of: pad.choice.grade) {
            if needsSession {
                asksSession = true
            }
        }
        .onChange(of: isOpenHere) { _, isOpen in
            if isOpen {
                foundHere()
            } else {
                pad.letGo()
            }
        }
        .sheet(isPresented: $asksSession, onDismiss: sessionSheetClosed) {
            GymSessionSheet(model: session, place: model.gym?.name ?? "this gym") { started in
                bar.changed(to: started)
                asksSession = false
                NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
            } logPast: {
                wantsPast = true
                asksSession = false
            }
        }
        .sheet(isPresented: $showsPast, onDismiss: pastSheetClosed) {
            PastSessionSheet(
                service: log, gymId: model.gymId, place: model.gym?.name, pick: pastPick, queue: queue, gyms: gyms,
                opened: { bar.logging.opened($0) }
            ) { closed in
                past = closed
                showsPast = false
            }
        }
        .bwToast($toast)
        // Hidden or deleted since it was picked: Home asks for another.
        .onChange(of: model.isMissing) { _, isMissing in
            if isMissing, bar.homeGymId == model.gymId {
                bar.homeSaved(nil)
                navigator.pages = [.chooseHome]
            }
        }
    }

    private var isOpenHere: Bool {
        bar.session?.gymId == model.gymId
    }

    private var needsSession: Bool {
        pad.choice.grade != nil && !isOpenHere
    }

    /// The map is read beside the page: neither waits for the other's reads.
    private func load() async {
        async let shown: Void = map.load()
        await model.load()
        await shown
    }

    @ViewBuilder
    private func page(reveal: @escaping () -> Void) -> some View {
        if let gym = model.gym {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                GymPageHead(gym: gym)
            }
            rest(of: gym, reveal: reveal) {
                mapNotice
                GymSectionsList(gymId: model.gymId, sections: model.sections, error: model.sectionsError)
            }
        } else if model.isMissing {
            BWPageTitle("Gym")
            BWEmptyState(message: "Gym not found.")
        } else if let error = model.error {
            BWEmptyState(title: "The gym is not available", message: error) {
                Button("Try again") { Task { await load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        } else {
            BWLoadingText()
        }
    }

    private func mapPage(of gym: Gym, reveal: @escaping () -> Void) -> some View {
        GymMapPage(
            model: map, service: gyms, loads: model.loads, isLoggable: !gym.isHidden,
            notices: GymMapNotice.of(gym: gym, error: model.error, sectionsError: model.sectionsError, mapFailed: map.failed)
        ) {
            GymPageHead(gym: gym)
        } rest: {
            rest(of: gym, showsNotices: false, reveal: reveal) { EmptyView() }
        }
    }

    @ViewBuilder
    private var mapNotice: some View {
        if map.failed {
            BWNotice(text: "The map could not be loaded.", kind: .danger)
        }
    }

    private func rest<Sections: View>(
        of gym: Gym, showsNotices: Bool = true, reveal: @escaping () -> Void, @ViewBuilder sections: () -> Sections
    ) -> some View {
        GymPageRest(
            gym: gym, model: model, addition: addition, pad: pad, isOpenHere: isOpenHere,
            isReady: model.hasReadSections && map.hasRead, showsPad: $showsPad, showsNotices: showsNotices,
            reveal: reveal, logPast: logPast, sections: sections)
    }

    /// Without a grade tapped first.
    private func logPast() {
        pastPick = nil
        showsPast = true
    }

    private func sessionSheetClosed() {
        session.takeEnded()?.post()
        if wantsPast {
            // The grade goes with the past session.
            pastPick = pad.choice.label
            (wantsPast, showsPast) = (false, true)
        }
        foundHere()
        if needsSession {
            pad.letGo()
        }
        if session.mayHaveStarted {
            // The bar then finds the session, if there is one.
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        }
    }

    /// The bar found the session of a start whose answer was lost: "Save to Health" hears of the one it ended, once no
    /// sheet of this page is up.
    private func foundHere() {
        guard isOpenHere, !asksSession, !showsPast else {
            return
        }
        session.takeFound()?.post()
    }

    /// Only after the sheet has gone: "Save to Health" may ask for the attempts in a sheet of its own.
    private func pastSheetClosed() {
        if let closed = past, closed.added != nil {
            closed.ended?.post()
            toast = "Session added"
        }
        past = nil
        foundHere()
        // Also when it was swiped away: an answer lost before that may hide a session that was added.
        NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
    }
}
