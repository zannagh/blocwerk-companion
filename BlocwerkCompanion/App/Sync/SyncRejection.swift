import Foundation

/// An action the instance refused and that is dropped: what it was and why, until it is dismissed.
struct SyncRejection: Equatable, Identifiable {
    let id: String
    let kind: String
    let message: String
}
