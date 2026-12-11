import Foundation

/// What a review write did (202, or 409 when nothing was written): how many answers were saved, whether all were, and
/// where it stopped otherwise.
struct ReviewAnswered: Decodable, Equatable, Sendable {
    var answered = 0
    var complete = false
    var counts: ReviewCounts?
    var failedKey: String?
    var error: String?

    private enum CodingKeys: String, CodingKey {
        case answered, complete, counts, failedKey, error
    }

    init(answered: Int, complete: Bool, failedKey: String? = nil, error: String? = nil) {
        self.answered = answered
        self.complete = complete
        self.failedKey = failedKey
        self.error = error
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        answered = try c.decodeIfPresent(Int.self, forKey: .answered) ?? 0
        complete = try c.decodeIfPresent(Bool.self, forKey: .complete) ?? false
        counts = try c.decodeIfPresent(ReviewCounts.self, forKey: .counts)
        failedKey = try c.decodeIfPresent(String.self, forKey: .failedKey)
        error = try c.decodeIfPresent(String.self, forKey: .error)
    }
}
