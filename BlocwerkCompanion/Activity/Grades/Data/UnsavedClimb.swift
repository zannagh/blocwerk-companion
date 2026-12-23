import Foundation

/// A climb a save did not get through with. The same tap sends the same request again.
struct UnsavedClimb: Equatable, Sendable {
    let request: GradeClimbRequest
    /// Some try's answer was lost, so the instance may have the climb. It stays so whatever later tries say, until the
    /// instance answers this one.
    var mayHaveArrived = false
}
