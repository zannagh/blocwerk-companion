import Foundation

/// The grade votes for a device key (`…/grade-vote`). A refusal's `{ message }` is thrown as `APIError.rejected`; a
/// bare 404 (an instance without the route) as `APIError.status(404)`.
struct HTTPGradeVoteService: GradeVoteService {
    let client: APIClient

    func votes(_ boulder: String) async throws -> GradeVotes {
        try await client.worded("GET", "\(boulder)/grade-vote")
    }

    func vote(_ boulder: String, _ request: GradeVoteRequest) async throws -> GradeVotes {
        try await client.worded("PUT", "\(boulder)/grade-vote", body: request)
    }

    func withdraw(_ boulder: String, lap: Int) async throws -> GradeVotes {
        try await client.worded("DELETE", "\(boulder)/grade-vote?lap=\(lap)")
    }

    func decide(_ boulder: String, _ request: GradeDecisionRequest) async throws -> GradeVotes {
        try await client.worded("POST", "\(boulder)/grade-vote/decide", body: request)
    }
}
