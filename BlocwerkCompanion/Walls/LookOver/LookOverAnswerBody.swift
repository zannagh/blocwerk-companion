import Foundation

/// `POST …/look-over/findings/{id}/answer`: the answer, and the boulders as read (the server refuses with 409 when
/// other boulders use the hold by now).
struct LookOverAnswerBody: Encodable, Equatable, Sendable {
    let answer: LookOverAnswerKind
    let expectedBoulderIds: [UUID]
    /// "Use the new hold" per boulder: those that use it, the others become historic. Left out, all of them move.
    var newHoldBoulderIds: [UUID]?
    /// "It is this hold": the hold of the photo it is.
    var targetHoldId: UUID?
    /// "It is here": where it is now.
    var spot: LookOverSpotBody?
}
