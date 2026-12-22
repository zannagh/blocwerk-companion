import Foundation

/// The session page's routes. An instance without one answers 404.
extension APIActivityService {
    func finishSession(_ live: ClimbingSession) async throws -> SessionFinish {
        let data = try await client.send(ActivityPaths.finishSession(live), method: "POST")
        return try DocumentDecoder.decode(SessionFinish.self, from: data)
    }

    /// A refusal (409) comes back as `APIError.rejected` with the instance's sentence.
    func setSessionProject(_ id: UUID, boulderId: UUID?) async throws -> ClimbingSession {
        let body = try JSONEncoder().encode(SessionProjectRequest(boulderId: boulderId))
        let (data, http) = try await client.response(ActivityPaths.sessionProject(id), method: "PUT", body: body)
        switch http.statusCode {
        case 200..<300:
            return try DocumentDecoder.decode(ClimbingSession.self, from: data)
        case 401:
            await client.onUnauthorized()
            throw APIError.unauthorized
        case 409:
            throw RefusalMessage.read(from: data).map(APIError.rejected) ?? APIError.status(409)
        default:
            throw APIError.status(http.statusCode)
        }
    }

    func keepSession(_ live: ClimbingSession) async throws -> ClimbingSession {
        let data = try await client.send(ActivityPaths.keepSession(live), method: "POST")
        return try DocumentDecoder.decode(ClimbingSession.self, from: data)
    }

    func setSessionRating(_ activityId: UUID, rating: Int?) async throws {
        let body = try JSONEncoder().encode(SessionRatingRequest(rating: rating))
        try await client.send(ActivityPaths.rating(activityId), method: "PUT", body: body)
    }
}
