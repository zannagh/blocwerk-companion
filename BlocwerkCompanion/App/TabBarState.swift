import Foundation
import Observation

/// What the bottom bar shows beyond its plain tabs: Home while signed in, with the home wall it opens, and Session, in
/// Home's place, while there is a live session. Read from the instance (profile and active session), kept when it cannot
/// be reached; the session also across a restart (`SessionStore`).
@MainActor
@Observable
final class TabBarState {
    /// A page that fills the screen hides the bar while it shows.
    var isHidden = false
    /// The home wall as last read or saved: `nil` while it was not read, an inner `nil` for "none", also with a gym as home.
    private(set) var home: UUID??
    /// The gym that is home instead of a wall.
    private(set) var homeGymId: UUID?
    /// The instance lets a gym be home.
    var takesHomeGym = false
    /// The reader is known to only visit the home wall: a public one they are no member of.
    private(set) var visitsHome = false
    /// Public walls opened by a link that the reader is known to only visit.
    private(set) var linkedVisits: Set<UUID> = []
    var session: ClimbingSession? {
        didSet { store?.save(session) }
    }
    /// The past session that is open for logging, if any.
    let logging = OpenPastSession()
    /// A session just ended here, to be rated.
    var finished: SessionFinish?
    var isEnding = false
    /// Why the last End session did not work.
    var endError: String?
    var isSettingProject = false
    /// Why the last change of the project, or "Still climbing", did not work.
    var sessionNotice: String?
    /// The zone the instance counts this person's days in.
    var dayZone = TimeZone.gmt
    /// Where Browse leads during a session.
    let lastBoulders = LastBoulders()

    /// The zone this run told the instance, so a refusal is not repeated with every read.
    @ObservationIgnored var reportedZone: String?
    @ObservationIgnored private var store: SessionStore?
    /// Counts the changes made here: a read that began before one no longer says what is.
    @ObservationIgnored private var changes = 0

    /// Counts the switches to another instance or account: an answer for the one before is dropped.
    @ObservationIgnored private(set) var resets = 0
    /// Counts the walls joined: an answer about a wall asked for before one no longer says what is.
    @ObservationIgnored private(set) var joins = 0

    var homeWallId: UUID? {
        home ?? nil
    }

    var homePlace: HomePlace? {
        homeGymId.map(HomePlace.gym) ?? homeWallId.map(HomePlace.wall)
    }

    var visitedWallId: UUID? {
        visitsHome ? homeWallId : nil
    }

    /// Every wall that opens as a visitor's: the home wall, or one a link opened.
    var visitedWalls: Set<UUID> {
        linkedVisits.union([visitedWallId].compactMap(\.self))
    }

    /// Browse, Activity, Home (Session while one is live; the wall is then on the session page), Tools, Profile. A
    /// reader who is signed out has no Home. A past session open for logging adds Logging after the live one, and takes
    /// Home's place when none is live.
    func items(signedIn: Bool) -> [BarItem] {
        let hasHome = signedIn || DebugLaunch.tabSamples?.contains("home") == true
        let isLogging = logging.session != nil
        let middle: BarItem? = session != nil ? .tab(.session) : hasHome && !isLogging ? .home : nil
        let dot: BarItem? = isLogging ? .tab(.logging) : nil
        return [.tab(.walls), .tab(.activity)] + [middle, dot].compactMap { $0 } + [.tab(.tools), .tab(.profile)]
    }

    /// The tabs the system's tab view holds. Beyond five it moves the last ones into its own "More" list, whose bar
    /// offers a way back to that list; so Session and Logging are there only while they exist, and come last.
    func tabs(keeping selection: AppTab) -> [AppTab] {
        var tabs: [AppTab] = [.walls, .activity, .tools, .profile]
        if session != nil || selection == .session {
            tabs.append(.session)
        }
        if logging.session != nil || selection == .logging {
            tabs.append(.logging)
        }
        return tabs
    }

    /// Asks the active instance; signed out, there is nothing to show.
    func refresh(instances: InstanceStore, signedIn: Bool, accountId: UUID? = nil) async {
        if let samples = DebugLaunch.tabSamples {
            // Without the word, what was chosen in this run stays.
            let isHome = samples.contains("home")
            take(
                isHome ? DebugLaunch.sampleWallId : homeWallId, isHome && samples.contains("public") ? .visitor : .unknown,
                gym: isHome ? nil : homeGymId)
            takesHomeGym = samples.contains("gyms")
            session = session ?? (samples.contains("session") ? DebugLaunch.sampleSession(samples) : nil)
            if samples.contains("logging"), logging.session == nil, !FixtureLoggingState.isFinished {
                logging.opened(DebugLaunch.sampleLogging)
            } else if FixtureLoggingState.isFinished, logging.session != nil {
                logging.clear()
            }
            finished = finished ?? (samples.contains("ended") ? DebugLaunch.sampleFinish : nil)
            return
        }
        guard signedIn, let client = instances.client else {
            reset()
            return
        }
        restore(from: SessionStore(partition: WallCaches.partition(for: client.baseURL), accountId: accountId))
        let seen = changes
        let profiles = APIProfileService(client: client)
        let access = AccessRequestAPI.home(on: instances)
        async let read = try? await Self.readHome(from: profiles, access: access)
        let activity = APIActivityService(client: client)
        async let live = Self.liveSession(from: activity)
        async let open: Void = logging.refresh(using: activity)
        // What could not be read keeps its last value.
        let home = await read
        let answer = await live
        await open
        guard seen == changes else {
            return
        }
        apply(
            home: home.map(\.profile.homeWallId), gym: home?.profile.homeGym.id, standing: home?.standing ?? .unknown,
            session: answer)
        if let profile = home?.profile {
            takesHomeGym = profile.homeGym != .unsupported
            GradeScalePreference.remember(profile, instance: profiles.cacheIdentity)
            await takeZone(of: profile) { try await profiles.update($0) }
        }
    }

    /// What the instance says, an inner `nil` for "none"; `nil` when it could not be read. `try?` alone would make both
    /// "none", and the session page, with what was picked on it, would go away with the connection.
    static func liveSession(from service: any ActivityService) async -> ClimbingSession?? {
        do {
            return .some(try await service.activeSession())
        } catch {
            return nil
        }
    }

    /// Takes what a read answered: `nil` for a read that failed (kept), an inner `nil` for "none".
    func apply(home: UUID??, gym: UUID? = nil, standing: WallStanding = .unknown, session: ClimbingSession??) {
        if let home {
            take(home, standing, gym: gym)
        }
        if let session {
            self.session = session
        }
    }

    /// Shows the session kept from an earlier run, until the instance answers.
    func restore(from store: SessionStore) {
        // The account not known for a moment: what is shown stays.
        guard self.store?.key != store.key || (store.accountId != nil && self.store?.accountId != store.accountId) else {
            return
        }
        // Reads begun for the instance or account before do not count.
        changes += 1
        self.store = nil
        session = store.load()
        self.store = store
    }

    /// Takes a session as a write left it, over any read still under way.
    func changed(to session: ClimbingSession?) {
        changes += 1
        self.session = session
    }

    /// Takes the home as a save left it, over any read still under way.
    func homeSaved(_ wallId: UUID?, standing: WallStanding = .unknown, gym: UUID? = nil) {
        changes += 1
        take(wallId, standing, gym: gym)
    }

    /// The reader became a member of this wall: the visitor's mark goes at once.
    func joined(_ wallId: UUID) {
        joins += 1
        linkedVisits.remove(wallId)
        if wallId == homeWallId {
            changes += 1
            visitsHome = false
        }
    }

    /// Takes where the reader stands with a wall a link opened; what was known stays when nobody could say.
    func linkOpened(_ wallId: UUID, _ standing: WallStanding) {
        if standing.isVisit(keeping: linkedVisits.contains(wallId)) {
            linkedVisits.insert(wallId)
        } else {
            linkedVisits.remove(wallId)
        }
    }

    /// A home wall that is gone counts as none, so Home asks for another.
    private func take(_ wallId: UUID?, _ standing: WallStanding, gym: UUID?) {
        homeGymId = gym
        let known = visitsHome && home == .some(wallId)
        let next = standing == .gone ? nil : wallId
        visitsHome = next != nil && standing.isVisit(keeping: known)
        home = .some(next)
        // From here on the home wall's own mark says it.
        if let wallId, standing != .unknown {
            linkedVisits.remove(wallId)
        }
    }

    /// Something a read brings was changed: reads begun before do not count.
    func dropReads() {
        changes += 1
    }

    /// Forgets what was read, for another instance or account; what is kept on disk stays with its instance.
    func reset() {
        changes += 1
        resets += 1
        store = nil
        home = nil
        (homeGymId, takesHomeGym) = (nil, false)
        visitsHome = false
        linkedVisits = []
        session = nil
        logging.clear()
        finished = nil
        endError = nil
        sessionNotice = nil
        dayZone = .gmt
        reportedZone = nil
        lastBoulders.forget()
    }
}
