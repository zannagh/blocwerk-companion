import Foundation
import Observation

/// What the bottom bar shows beyond its plain tabs: Home while an account has a home wall, and Session, in Activity's
/// place, while it has a live session. Read from the instance (profile and active session), kept when it cannot be
/// reached.
@MainActor
@Observable
final class TabBarState {
    private(set) var homeWallId: UUID?
    private(set) var session: ClimbingSession?
    private(set) var isEnding = false
    /// Why the last End session did not work.
    private(set) var endError: String?

    var sessionWallId: UUID? { session?.wallId }

    /// Walls, Home (when set), Session instead of Activity (while live), Tools, Profile.
    var items: [BarItem] {
        var items: [BarItem] = [.tab(.walls)]
        if let homeWallId {
            items.append(.home(wallId: homeWallId))
        }
        items.append(session.map { .session(wallId: $0.wallId) } ?? .tab(.activity))
        items += [.tab(.tools), .tab(.profile)]
        return items
    }

    /// Asks the active instance; signed out, there is nothing to show.
    func refresh(instances: InstanceStore, signedIn: Bool) async {
        if let samples = DebugLaunch.tabSamples {
            homeWallId = samples.contains("home") ? DebugLaunch.sampleWallId : nil
            session = samples.contains("session") ? DebugLaunch.sampleSession : nil
            return
        }
        guard signedIn, let client = instances.client else {
            reset()
            return
        }
        async let profile = try? await APIProfileService(client: client).profile()
        async let live: ClimbingSession?? = try? await APIActivityService(client: client).activeSession()
        // What could not be read keeps its last value.
        let home = await profile
        let answer = await live
        apply(home: home.map(\.homeWallId), session: answer)
    }

    /// Takes what a read answered: `nil` for a read that failed (kept), an inner `nil` for "none".
    func apply(home: UUID??, session: ClimbingSession??) {
        if let home {
            homeWallId = home
        }
        if let session {
            self.session = session
        }
    }

    /// Ends the live session, as Activity's add menu does; the Session item goes at once.
    func endSession(instances: InstanceStore) async {
        guard let client = instances.client, !isEnding else {
            return
        }
        isEnding = true
        endError = nil
        defer { isEnding = false }
        do {
            if DebugLaunch.tabSamples == nil {
                try await APIActivityService(client: client).endSession()
            }
            session = nil
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        } catch {
            endError = ActivityError.message(for: error, doing: "end the session")
        }
    }

    /// Forgets what was read, for another instance or account.
    func reset() {
        homeWallId = nil
        session = nil
        endError = nil
    }
}
