import Foundation

/// What the pill reads at one moment: the connection, the account, the actions waiting and the ones refused.
struct SyncSnapshot: Equatable {
    var isOnline = true
    var isSignedIn = true
    /// Actions saved on this device that have not gone out (waiting marks and uploads in progress).
    var pending = 0
    var rejected: [SyncRejection] = []
    /// What waits can only go with an updated app.
    var needsUpdate = false
    /// The instance announced an update.
    var maintenance: SyncMaintenance?
}
