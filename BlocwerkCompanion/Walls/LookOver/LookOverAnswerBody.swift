import Foundation

/// `POST …/look-over/findings/{id}/answer`: the answer, and the boulders as read (the server refuses with 409 when
/// other boulders use the hold by now). Every boulder moves for "use the new hold": the per-boulder choice is on the web.
struct LookOverAnswerBody: Encodable, Equatable, Sendable {
    let answer: LookOverAnswerKind
    let expectedBoulderIds: [UUID]
}
