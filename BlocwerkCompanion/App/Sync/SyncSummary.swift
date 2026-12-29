import Foundation

/// The lasting state of the connection and the queue, as the web pill words it: "Sign in to sync", "Offline · 2",
/// "Uploading · 3". Nothing when all is well.
struct SyncSummary: Equatable {
    var tone: SyncTone
    /// Shown over a passing bubble: a session to sign in to.
    var isUrgent = false
    /// Offers Sign in.
    var needsSignIn = false
    var label: String
    var detail: String

    static func make(from snapshot: SyncSnapshot) -> SyncSummary? {
        let count = snapshot.pending
        // Offline outranks an update notice: a device with no network cannot know whether one is happening.
        if snapshot.isOnline, let maintenance = snapshot.maintenance {
            return SyncSummary(
                tone: .warn, isUrgent: true, label: maintenance.message ?? "Blocwerk is updating…",
                detail: "The server is being updated. What you have queued stays saved on this device.")
        }
        if !snapshot.isSignedIn, count > 0 {
            return SyncSummary(
                tone: .warn, isUrgent: true, needsSignIn: true, label: "Sign in to sync",
                detail: "Your session ended. \(actions(count)) saved on this device.")
        }
        if !snapshot.isOnline {
            return SyncSummary(
                tone: .warn, label: count > 0 ? "Offline · \(count)" : "Offline",
                detail: count > 0
                    ? "\(actions(count)) saved on this device, waiting for a connection."
                    : "No connection. Ascents, ratings and comments still work and sync later.")
        }
        if count > 0, snapshot.needsUpdate {
            return SyncSummary(
                tone: .warn, label: "Update to sync · \(count)",
                detail: "\(actions(count)) saved on this device until the app is updated.")
        }
        if count > 0 {
            return SyncSummary(tone: .info, label: "Uploading · \(count)", detail: "\(actions(count)) still to send.")
        }
        return nil
    }

    /// "1 change" or "3 changes".
    static func changes(_ count: Int) -> String {
        count == 1 ? "1 change" : "\(count) changes"
    }

    private static func actions(_ count: Int) -> String {
        count == 1 ? "1 action is" : "\(count) actions are"
    }
}
