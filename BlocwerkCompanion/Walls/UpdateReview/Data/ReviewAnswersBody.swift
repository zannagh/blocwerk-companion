import Foundation

/// `POST …/review/answers`: answers applied in order, the first refusal stops the rest.
struct ReviewAnswersBody: Encodable, Sendable {
    let answers: [ReviewAnswerItem]
}
