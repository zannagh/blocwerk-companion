import Foundation

/// The grade discussion of one boulder; `boulder` is its path on the instance. Every call answers the discussion as it
/// is then.
protocol GradeDiscussionService: Sendable {
    func discussion(_ boulder: String, lap: Int?, includeClosed: Bool) async throws -> GradeDiscussionAnswer
    func post(_ boulder: String, _ request: GradeDiscussionPost) async throws -> GradeDiscussionAnswer
    func delete(_ boulder: String, messageId: UUID, lap: Int?) async throws -> GradeDiscussionAnswer
}
