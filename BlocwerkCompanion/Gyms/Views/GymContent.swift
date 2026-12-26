import SwiftUI

/// A gym's sections, logging by grade, the reader's climbs there, and its walls. With sections the grade pad stands folded
/// under them. Every climb belongs to a session: a grade tapped while none is open here asks for one first.
struct GymContent: View {
    private let log: any ActivityService
    private let queue: MarkQueue?
    @State private var model: GymPageModel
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
    @Environment(\.openSession) private var openSession

    init(gymId: UUID, gyms: any GymService, log: any ActivityService, queue: MarkQueue? = nil) {
        self.log = log
        self.queue = queue
        _model = State(initialValue: GymPageModel(gymId: gymId, service: gyms, log: log, queue: queue))
        _addition = State(initialValue: SectionAddModel(gymId: gymId, service: gyms))
        _pad = State(initialValue: GradeLogModel(service: log, gymId: gymId, queue: queue))
        _session = State(initialValue: GymSessionModel(gymId: gymId, service: log))
    }

    var body: some View {
        ScrollViewReader { proxy in
            BWPage { page { proxy.scrollTo(GradeLogCard.answer) } }
        }
        .bwTopBar()
        .refreshable { await model.load() }
        .task { await model.load() }
        // Opened again by a link while it is in front.
        .onChange(of: navigator.openings) { Task { await model.load() } }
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
            PastSessionSheet(service: log, gymId: model.gymId, place: model.gym?.name, pick: pastPick, queue: queue) { closed in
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

    @ViewBuilder
    private func page(reveal: @escaping () -> Void) -> some View {
        if let gym = model.gym {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                SessionBackLink(place: .gym(gym.id))
                BWPageTitle(title: gym.name) {
                    if gym.offersReport {
                        ModerationMenu(target: ReportTarget(kind: .gym, targetId: gym.id, wallId: nil))
                    }
                }
                Text(gym.address).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            if gym.isHidden {
                BWNotice(text: "This gym is hidden: only the people who run it see it, and nothing can be logged in it.")
            } else if isOpenHere {
                sessionHere
            }
            GymTeamRow(gym: gym)
            if model.hasReadSections {
                GymSectionsList(model: model)
                if gym.myRole != nil, !gym.isHidden {
                    GymSectionAdd(gym: model, model: addition)
                }
                if !gym.isHidden {
                    logging(in: gym, reveal: reveal)
                }
                GymClimbsCard(model: model)
                GymWallsSection(model: model, gym: gym)
            } else {
                BWLoadingText()
            }
        } else if model.isMissing {
            BWPageTitle("Gym")
            BWEmptyState(message: "Gym not found.")
        } else if let error = model.error {
            BWEmptyState(title: "The gym is not available", message: error) {
                Button("Try again") { Task { await model.load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        } else {
            BWLoadingText()
        }
    }

    private var sessionHere: some View {
        HStack(spacing: BWSpace.m) {
            Text("You're in a session here.").bwFont(.secondary).foregroundStyle(.bwText)
            Spacer(minLength: 0)
            if let openSession {
                Button("Go to session", action: openSession)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    /// Open where the gym has no sections; under them it is for what stands in none.
    @ViewBuilder
    private func logging(in gym: Gym, reveal: @escaping () -> Void) -> some View {
        if model.sections.isEmpty {
            gradePad(in: gym, reveal: reveal)
        } else {
            DisclosureGroup(isExpanded: $showsPad) {
                VStack(alignment: .leading, spacing: BWSpace.xl) { gradePad(in: gym, reveal: reveal) }
                    .padding(.top, BWSpace.m)
            } label: {
                Text("Not in a section? Log by grade")
                    .bwFont(.button)
                    .foregroundStyle(.bwTextHeading)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .tint(.bwTextSecondary)
        }
    }

    @ViewBuilder
    private func gradePad(in gym: Gym, reveal: @escaping () -> Void) -> some View {
        if gym.syncedFromTopLogger == true {
            BWNotice(text: "You have climbs from this gym that were imported from TopLogger. If you log one of them here again, it may count twice.")
        }
        GradeLogCard(model: pad, canLog: isOpenHere, reveal: reveal)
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
