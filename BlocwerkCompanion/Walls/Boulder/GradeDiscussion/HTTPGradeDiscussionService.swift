import Foundation

/// The grade discussion of a boulder (`…/grade-discussion`). A refusal's `{ message }` is thrown as
/// `APIError.rejected`; a 404 (an instance without the route) as `APIError.status(404)`.
struct HTTPGradeDiscussionService: GradeDiscussionService {
    let client: APIClient

    func discussion(_ boulder: String, lap: Int?, includeClosed: Bool) async throws -> GradeDiscussionAnswer {
        var query: [String] = []
        if let lap {
            query.append("lap=\(lap)")
        }
        if includeClosed {
            query.append("includeClosed=true")
        }
        return try await client.worded("GET", "\(boulder)/grade-discussion" + Self.suffix(query))
    }

    func post(_ boulder: String, _ request: GradeDiscussionPost) async throws -> GradeDiscussionAnswer {
        try await client.worded("POST", "\(boulder)/grade-discussion", body: request)
    }

    func delete(_ boulder: String, messageId: UUID, lap: Int?) async throws -> GradeDiscussionAnswer {
        let query = lap.map { ["lap=\($0)"] } ?? []
        return try await client.worded(
            "DELETE", "\(boulder)/grade-discussion/messages/\(WallPaths.id(messageId))" + Self.suffix(query))
    }

    static func suffix(_ query: [String]) -> String {
        query.isEmpty ? "" : "?" + query.joined(separator: "&")
    }
}
