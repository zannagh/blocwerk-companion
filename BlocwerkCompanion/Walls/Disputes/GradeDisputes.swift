import Foundation

/// The answer of `GET /api/v1/walls/{w}/grade-disputes`.
struct GradeDisputes: Decodable, Sendable {
    let disputes: [GradeDispute]
}
