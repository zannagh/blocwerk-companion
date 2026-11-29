import Foundation
import Observation

/// What the bottom bar shows beyond its four tabs: Home while an account has a home wall, Session while it has a live
/// session. Read from the instance (profile and active session), kept when it cannot be reached.
@MainActor
@Observable
final class TabBarState {
    private(set) var homeWallId: UUID?
    private(set) var sessionWallId: UUID?

    /// Walls, Home (when set), Session (while live), Activity, Tools, Profile.
    var items: [BarItem] {
        var items: [BarItem] = [.tab(.walls)]
        if let homeWallId {
            items.append(.home(wallId: homeWallId))
        }
        if let sessionWallId {
            items.append(.session(wallId: sessionWallId))
        }
        items += [.tab(.activity), .tab(.tools), .tab(.profile)]
        return items
    }

    /// Asks the active instance; signed out, there is nothing to show.
    func refresh(instances: InstanceStore, signedIn: Bool) async {
        if let samples = DebugLaunch.tabSamples {
            homeWallId = samples.contains("home") ? DebugLaunch.sampleWallId : nil
            sessionWallId = samples.contains("session") ? DebugLaunch.sampleWallId : nil
            return
        }
        guard signedIn, let client = instances.client else {
            homeWallId = nil
            sessionWallId = nil
            return
        }
        async let profile = try? await APIProfileService(client: client).profile()
        async let session: ClimbingSession?? = try? await APIActivityService(client: client).activeSession()
        // What could not be read keeps its last value.
        let home = await profile
        let live = await session
        apply(home: home.map(\.homeWallId), session: live.map { $0?.wallId })
    }

    /// Takes what a read answered: `nil` for a read that failed (kept), an inner `nil` for "none".
    func apply(home: UUID??, session: UUID??) {
        if let home {
            homeWallId = home
        }
        if let session {
            sessionWallId = session
        }
    }

    /// Forgets what was read, for another instance or account.
    func reset() {
        homeWallId = nil
        sessionWallId = nil
    }
}
