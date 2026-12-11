import Foundation

/// One thing to check in the update review (`GET …/refresh/{r}/review`, `items`).
struct ReviewItem: Codable, Equatable, Identifiable, Sendable {
    /// Stable key: `c-{card}`, `k-{old hold}`, `n-{detection}`, `d-{detection}`, `r-{suggestion}` or `m-{hold}`.
    let key: String
    let group: ReviewGroup
    var panelId: UUID?
    var oldHoldId: UUID?
    var stagedHoldId: UUID?
    var holdName: String?
    var boulders: [String] = []
    var confidence: Double?
    /// Why the triage left a detection out, or where a measured move went.
    var reason: String?
    /// The answers it takes, in button order.
    var answers: [ReviewAnswer] = []
    /// What Apply does when nobody answers.
    var suggested: ReviewAnswer
    /// A person's answer, or nil.
    var answer: ReviewAnswer?
    var answeredBy: String?
    /// An unanswered item becomes a look-over finding after Apply.
    var leavesFinding = false
    /// The spot on the new photo (0…1), when known.
    var x: Double?
    var y: Double?

    var id: String {
        key
    }

    var isAnswered: Bool {
        answer != nil
    }

    /// Stays open for the look-over when Apply runs now: unanswered, or answered "not the same hold" (the server's rule).
    var isOpen: Bool {
        leavesFinding && (answer == nil || answer == .notSame)
    }

    /// The answers a person can press (one the app does not know is never sent).
    var buttons: [ReviewAnswer] {
        answers.filter(\.isSendable)
    }

    /// The same item as answered here, before the server confirms it (`undo` clears the answer).
    func answered(_ given: ReviewAnswer) -> ReviewItem {
        var copy = self
        copy.answer = given == .undo ? nil : given
        copy.answeredBy = nil
        return copy
    }

    private enum CodingKeys: String, CodingKey {
        case key, group, panelId, oldHoldId, stagedHoldId, holdName, boulders, confidence, reason, answers, suggested
        case answer, answeredBy, leavesFinding, x, y
    }

    init(key: String, group: ReviewGroup, suggested: ReviewAnswer, answers: [ReviewAnswer] = []) {
        self.key = key
        self.group = group
        self.suggested = suggested
        self.answers = answers
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        key = try c.decode(String.self, forKey: .key)
        group = try c.decode(ReviewGroup.self, forKey: .group)
        panelId = try c.decodeIfPresent(UUID.self, forKey: .panelId)
        oldHoldId = try c.decodeIfPresent(UUID.self, forKey: .oldHoldId)
        stagedHoldId = try c.decodeIfPresent(UUID.self, forKey: .stagedHoldId)
        holdName = try c.decodeIfPresent(String.self, forKey: .holdName)
        boulders = try c.decodeIfPresent([String].self, forKey: .boulders) ?? []
        confidence = try c.decodeIfPresent(Double.self, forKey: .confidence)
        reason = try c.decodeIfPresent(String.self, forKey: .reason)
        answers = try c.decodeIfPresent([ReviewAnswer].self, forKey: .answers) ?? []
        suggested = try c.decode(ReviewAnswer.self, forKey: .suggested)
        answer = try c.decodeIfPresent(ReviewAnswer.self, forKey: .answer)
        answeredBy = try c.decodeIfPresent(String.self, forKey: .answeredBy)
        leavesFinding = try c.decodeIfPresent(Bool.self, forKey: .leavesFinding) ?? false
        x = try c.decodeIfPresent(Double.self, forKey: .x)
        y = try c.decodeIfPresent(Double.self, forKey: .y)
    }
}
