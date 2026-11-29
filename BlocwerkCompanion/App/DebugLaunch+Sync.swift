import Foundation

extension DebugLaunch {
    /// `-bwSyncExpanded YES` opens the pill's panel.
    static var syncExpanded: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwSyncExpanded")
        #else
        false
        #endif
    }

    /// `-bwSyncSample offline|uploading|signin|conflict|maintenance` shows the connection pill in that state without a network.
    static var syncSample: SyncSnapshot? {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "bwSyncSample") {
        case "offline": SyncSnapshot(isOnline: false, pending: 2)
        case "uploading": SyncSnapshot(pending: 3)
        case "maintenance": SyncSnapshot(maintenance: SyncMaintenance(message: nil))
        case "signin": SyncSnapshot(isSignedIn: false, pending: 2)
        case "conflict":
            SyncSnapshot(rejected: [
                SyncRejection(id: "a", kind: "Change", message: "You are not a member of this wall any more."),
                SyncRejection(id: "b", kind: "Upload", message: "Clip.mov: The file is over 1 GiB."),
            ])
        default: nil
        }
        #else
        nil
        #endif
    }
}
