import Foundation

/// The grade votes of one boulder, on a wall or in a gym's section: `boulder` is the boulder's path on the instance.
/// Every call answers the votes as they are then.
protocol GradeVoteService: Sendable {
    func votes(_ boulder: String) async throws -> GradeVotes
    func vote(_ boulder: String, _ request: GradeVoteRequest) async throws -> GradeVotes
    func withdraw(_ boulder: String, lap: Int) async throws -> GradeVotes
    func decide(_ boulder: String, _ request: GradeDecisionRequest) async throws -> GradeVotes
}
