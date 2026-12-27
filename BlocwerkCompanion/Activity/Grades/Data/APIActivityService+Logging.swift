import Foundation

extension APIActivityService {
    func openPastSession(_ request: PastOpenRequest) async throws -> ClimbingSession {
        let data = try await client.postDocument(ActivityPaths.openPastSession, body: request)
        return try DocumentDecoder.decode(PastSessionAnswer.self, from: data).session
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
