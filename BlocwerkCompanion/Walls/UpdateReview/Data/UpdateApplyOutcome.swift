import Foundation

/// What `POST …/refresh/{r}/apply` answered: queued, or refused (409) because the summary changed, there is nothing to
/// apply, or the 3D re-check still holds the wall. A refusal names the run's status and the version to check now.
enum UpdateApplyOutcome: Equatable, Sendable {
    case accepted
    case refused(message: String, currentVersion: String?, status: Int?)
}
