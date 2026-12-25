import Foundation

/// What a finding's card shows and answers beyond the group actions' needs: the hold, its answers, and how it was
/// answered (`GET …/look-over/findings`).
struct LookOverAnswerDetails: Decodable, Equatable, Sendable {
    var holdId: UUID?
    var holdName: String?
    var converted = false
    var hasOld = false
    var hasModel = false
    var answers: [LookOverAnswerKind] = []
    var answer: LookOverAnswerKind?
    var answeredBy: String?
    var answerBoulders: Int?
    var clearedBoulders = 0
    var newHoldBoulders: Int?
    var canUndo = false
    /// The reader may say that a hold on the photo is this one (a merge, for wall admins).
    var canReassign = false
    /// 0 removed in the hold editor, 1 merged in the duplicate review, 2 checked there, 3 a hold was added on the spot.
    var closedReason: Int?
    var discardReason: String?

    private enum CodingKeys: String, CodingKey {
        case holdId, holdName, converted, hasOld, hasModel, answers, answer, answeredBy, answerBoulders, clearedBoulders
        case newHoldBoulders, canUndo, closedReason, discardReason, canReassign
    }

    init() {}

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        holdId = try c.decodeIfPresent(UUID.self, forKey: .holdId)
        holdName = try c.decodeIfPresent(String.self, forKey: .holdName)
        converted = try c.decodeIfPresent(Bool.self, forKey: .converted) ?? false
        hasOld = try c.decodeIfPresent(Bool.self, forKey: .hasOld) ?? false
        hasModel = try c.decodeIfPresent(Bool.self, forKey: .hasModel) ?? false
        answers = try c.decodeIfPresent([LookOverAnswerKind].self, forKey: .answers) ?? []
        answer = try c.decodeIfPresent(LookOverAnswerKind.self, forKey: .answer)
        answeredBy = try c.decodeIfPresent(String.self, forKey: .answeredBy)
        answerBoulders = try c.decodeIfPresent(Int.self, forKey: .answerBoulders)
        clearedBoulders = try c.decodeIfPresent(Int.self, forKey: .clearedBoulders) ?? 0
        newHoldBoulders = try c.decodeIfPresent(Int.self, forKey: .newHoldBoulders)
        canUndo = try c.decodeIfPresent(Bool.self, forKey: .canUndo) ?? false
        closedReason = try c.decodeIfPresent(Int.self, forKey: .closedReason)
        discardReason = try c.decodeIfPresent(String.self, forKey: .discardReason)
        canReassign = try c.decodeIfPresent(Bool.self, forKey: .canReassign) ?? false
    }
}
