import Foundation

/// A run that failed part of the way. The sessions still too fresh are looked at again all the same.
struct HealthSaveFailure: Error {
    let cause: any Error
    /// When a session that is still too fresh can be looked at again.
    let next: Date?
}
