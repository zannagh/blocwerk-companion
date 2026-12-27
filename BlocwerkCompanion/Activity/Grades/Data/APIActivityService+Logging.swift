import Foundation

extension APIActivityService {
    func openPastSession(_ request: PastOpenRequest) async throws -> ClimbingSession {
        // Worded: a new server's 404 (wall not a member, hidden gym) carries a message and is a refusal; only a bare
        // 404 is an older server without the route.
        let answer: PastSessionAnswer = try await client.worded("POST", ActivityPaths.openPastSession, body: request)
        return answer.session
    }

    func loggingSession() async throws -> ClimbingSession? {
        let answer: PastSessionAnswer? = try await client.getOptional(ActivityPaths.loggingSession)
        return answer?.session
    }

    func finishLogging(_ id: UUID) async throws -> ClimbingSession {
        let data = try await client.send(ActivityPaths.finishLogging(id), method: "POST")
        return try DocumentDecoder.decode(PastSessionAnswer.self, from: data).session
    }
}
