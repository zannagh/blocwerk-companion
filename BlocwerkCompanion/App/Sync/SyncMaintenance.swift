import Foundation

/// The instance announced that it is about to be updated (`GET /alive`): what it says, if it says anything.
struct SyncMaintenance: Equatable {
    var message: String?
}
