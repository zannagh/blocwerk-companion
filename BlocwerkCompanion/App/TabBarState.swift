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
    /// The home wall as last read or saved: `nil` while it was not read, an inner `nil` for "none".
    private(set) var home: UUID??
    var session: ClimbingSession? {
        didSet { store?.save(session) }
    }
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

    /// The zone this run told the instance, so a refusal is not repeated with every read.
    @ObservationIgnored var reportedZone: String?
    @ObservationIgnored private var store: SessionStore?
    /// Counts the changes made here: a read that began before one no longer says what is.
    @ObservationIgnored private var changes = 0

    /// Counts the switches to another instance or account: an answer for the one before is dropped.
    @ObservationIgnored private(set) var resets = 0

    var homeWallId: UUID? {
        home ?? nil
    }

    /// Browse, Activity, Home (Session while one is live; the wall is then on the session page), Tools, Profile. A
    /// reader who is signed out has no Home.
    func items(signedIn: Bool) -> [BarItem] {
        let hasHome = signedIn || DebugLaunch.tabSamples?.contains("home") == true
        let middle: BarItem? = session != nil ? .tab(.session) : hasHome ? .home : nil
        return [.tab(.walls), .tab(.activity)] + [middle].compactMap { $0 } + [.tab(.tools), .tab(.profile)]
    }

    /// Asks the active instance; signed out, there is nothing to show.
    func refresh(instances: InstanceStore, signedIn: Bool, accountId: UUID? = nil) async {
        if let samples = DebugLaunch.tabSamples {
            // Without the word, what was chosen in this run stays.
            home = .some(samples.contains("home") ? DebugLaunch.sampleWallId : homeWallId)
            session = session ?? (samples.contains("session") ? DebugLaunch.sampleSession(samples) : nil)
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
        async let profile = try? await profiles.profile()
        async let live = Self.liveSession(from: APIActivityService(client: client))
        // What could not be read keeps its last value.
        let home = await profile
        let answer = await live
        guard seen == changes else {
            return
        }
        apply(home: home.map(\.homeWallId), session: answer)
        if let home {
            GradeScalePreference.remember(home.gradeScale, instance: profiles.cacheIdentity)
            await takeZone(of: home) { try await profiles.update($0) }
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
    func apply(home: UUID??, session: ClimbingSession??) {
        if let home {
            self.home = home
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

    /// Takes the home wall as a save left it, over any read still under way.
    func homeSaved(_ wallId: UUID?) {
        changes += 1
        home = .some(wallId)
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
        session = nil
        finished = nil
        endError = nil
        sessionNotice = nil
        dayZone = .gmt
        reportedZone = nil
    }
}
