import Foundation

/// How sending a session's sets so far went.
enum TrainingSendOutcome {
    case saved
    /// The instance is older than the route: the session is sent whole at the end.
    case noRoute
    /// It may work later.
    case failed(any Error)
    /// The instance will never take it as it is, and says why.
    case refused(TrainingRefusal)
}
