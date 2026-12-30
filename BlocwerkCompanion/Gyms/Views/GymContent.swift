import SwiftUI

/// A gym's pages: info, map and sections, with logging by grade above the sections. Every climb belongs to a session: a
/// grade tapped while none is open here asks for one first.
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
    /// The page the reader turned to.
    @State private var page: GymPageTab?
    /// The grade pad above the sections is unfolded.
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
    @Environment(\.seesGymLevels) private var seesLevels

    init(gymId: UUID, gyms: any GymService, log: any ActivityService, queue: MarkQueue? = nil) {
        self.log = log
        self.queue = queue
        self.gyms = gyms
        _map = State(initialValue: GymMapModel(gymId: gymId, service: gyms, defaults: GymServices.defaults))
        _model = State(initialValue: GymPageModel(gymId: gymId, service: gyms, log: log, queue: queue))
        _addition = State(initialValue: SectionAddModel(gymId: gymId, service: gyms))
        _pad = State(initialValue: GradeLogModel(service: log, gymId: gymId, queue: queue))
        _session = State(initialValue: GymSessionModel(gymId: gymId, service: log))
    }

    var body: some View {
        // One view whichever page shows, so what hangs on it is not set up twice.
        ZStack {
            if let gym = model.gym, model.hasReadSections, map.hasRead {
                pager(of: gym)
            } else {
                BWPage { waiting }
            }
        }
        .bwTopBar()
        .refreshable { await load() }
        .task { await load() }
        .onDisappear { Task { await map.flushFilter() } }
        // Opened again by a link while it is in front.
        .onChange(of: navigator.openings) { Task { await load() } }
        // A section added or closed shows on the map too.
        .onChange(of: shownSections, initial: true) { map.sections = shownSections }
        // A past session open for logging here: the map and the lists are as they were on its day.
        .onChange(of: bar.logging.day(of: model.gymId), initial: true) { map.day = bar.logging.day(of: model.gymId) }
        .onChange(of: bar.logging.session?.id) { Task { await readDay() } }
        .onChange(of: loggingHere?.id, initial: true) { pad.sessionId = loggingHere?.id }
        .onChange(of: prefersFont, initial: true) { map.usesFont = prefersFont }
        .onChange(of: seesLevels, initial: true) { map.seesLevels = seesLevels }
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
        .modifier(GymMapWaitingClimbs(map: map, queue: queue))
        .movesClimbs { await model.readClimbs(quietly: true) }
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

    /// The past session open for logging in this gym: grades and ticks here go into it.
    private var loggingHere: ClimbingSession? {
        bar.logging.session.flatMap { $0.gymId == model.gymId ? $0 : nil }
    }

    private var needsSession: Bool {
        pad.choice.grade != nil && !isOpenHere && loggingHere == nil
    }

    /// The sections as they were on the day of that session, else as they are.
    private var shownSections: [GymSection] {
        bar.logging.day(of: model.gymId).map { $0.sections(from: model.sections) } ?? model.sections
    }

    /// Said above all pages.
    private var notices: [GymMapNotice] {
        guard let gym = model.gym else {
            return []
        }
        return GymMapNotice.of(gym: gym, error: model.error, sectionsError: showsMap ? model.sectionsError : nil, mapFailed: map.failed)
            + (loggingHere.map { [GymMapNotice(text: "Showing the gym as it was on \($0.shortDay).", isError: false)] } ?? [])
    }

    /// A map with nothing to open would hide that the sections could not be read.
    private var showsMap: Bool {
        map.isShown && !model.lacksSections
    }

    private func readDay() async {
        await bar.logging.readDay(using: gyms, zone: bar.dayZone)
    }

    /// The map is read beside the page: neither waits for the other's reads.
    private func load() async {
        async let shown: Void = map.load()
        async let day: Void = readDay()
        async let kept: Void = map.loadFilter()
        await model.load()
        _ = await (shown, day, kept)
    }

    /// Nil where the instance has no stars.
    private var star: (() -> Void)? {
        model.offersStars && model.gym?.hasStar == true ? { Task { toast = await model.toggleStar() } } : nil
    }

    @ViewBuilder
    private var waiting: some View {
        if let gym = model.gym {
            GymPageHead(gym: gym, star: star)
            BWLoadingText()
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

    private func pager(of gym: Gym) -> some View {
        GymPager(map: showsMap ? map : nil, asked: $page) {
            GymPageHead(gym: gym, star: star, isOpenHere: isOpenHere, notices: notices)
            if showsMap, let words = map.goneWords {
                GymMapKeptNote(words: words) { map.narrow(GymMapFilter()) }
            }
        } info: {
            GymInfoPage(gym: gym, model: model, service: gyms, hasMap: showsMap)
        } mapPage: {
            GymMapPage(model: map, service: gyms, loads: model.loads, isLoggable: !gym.isHidden)
        } sections: {
            ScrollViewReader { proxy in
                list(of: gym) { proxy.scrollTo(GradeLogCard.answer) }
            }
        }
    }

    private func list(of gym: Gym, reveal: @escaping () -> Void) -> some View {
        GymListPage(
            model: map, service: gyms, loads: model.loads, hasMap: showsMap, error: model.sectionsError, showOnMap: showOnMap
        ) {
            GymLogBox(
                gym: gym, pad: pad, hasSections: !model.sections.isEmpty, canLog: isOpenHere || loggingHere != nil,
                isOpen: $showsPad, reveal: reveal, logPast: logPast)
        } more: {
            if gym.myRole != nil, !gym.isHidden {
                GymSectionAdd(gym: model, model: addition)
            }
        }
    }

    private func showOnMap() {
        map.showOnMap()
        withAnimation(.easeOut(duration: 0.18)) { page = .map }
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
