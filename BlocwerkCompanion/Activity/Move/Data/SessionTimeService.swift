import Foundation

/// Changing the day or length of a session added afterwards. An instance older than the route answers a bare 404 or 405.
protocol SessionTimeService: Sendable {
    /// A refusal comes as `APIError.rejected` with the instance's sentence.
    func changeSessionTime(_ id: UUID, to request: SessionTimeRequest) async throws -> SessionTimeMove
}

extension SessionTimeService {
    func changeSessionTime(_ id: UUID, to request: SessionTimeRequest) async throws -> SessionTimeMove {
        throw APIError.status(404)
    }
}
