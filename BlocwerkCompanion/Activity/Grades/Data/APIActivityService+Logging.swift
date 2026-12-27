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

extension APIActivityService {
    /// A start on a wall. While a past session is open the instance refuses it with a 409 (a gym's or no place's start with a
    /// 400) and its sentence: that comes back as `APIError.rejected`.
    func start(_ request: StartSessionRequest) async throws -> ClimbingSession {
        let body = try JSONEncoder().encode(request)
        let (data, http) = try await client.response(ActivityPaths.sessions, method: "POST", body: body)
        switch http.statusCode {
        case 200..<300:
            return try DocumentDecoder.decode(ClimbingSession.self, from: data)
        case 401:
            await client.onUnauthorized()
            throw APIError.unauthorized
        case 429:
            throw APIError.rateLimited(retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
        case 400, 409:
            throw RefusalMessage.read(from: data).map(APIError.rejected) ?? APIError.status(http.statusCode)
        default:
            throw APIError.status(http.statusCode)
        }
    }
}
