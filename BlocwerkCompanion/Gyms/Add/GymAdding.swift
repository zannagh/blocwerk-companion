import Foundation

/// Adding a gym oneself (`POST /api/v1/gyms`), up to the instance's limit per account.
protocol GymAdding: Sendable {
    /// The new gym's id. A refusal with a way on is a `GymAddRefusal`.
    func add(_ gym: NewGym) async throws -> UUID
}

extension GymAdding {
    func add(_ gym: NewGym) async throws -> UUID { throw APIError.status(404) }
}

extension APIGymService {
    func add(_ gym: NewGym) async throws -> UUID {
        let (data, http) = try await client.response(GymPaths.gyms, method: "POST", body: JSONEncoder().encode(gym))
        let message = RefusalMessage.read(from: data)
        switch (http.statusCode, message) {
        case (200..<300, _):
            return try JSONDecoder().decode(Added.self, from: data).id
        case (401, _):
            await client.onUnauthorized()
            throw APIError.unauthorized
        case (403, let words?) where (try? JSONDecoder().decode(MarkRefusal.self, from: data))?.code == TermsRefusal.code:
            throw GymAddRefusal.termsNotAccepted(words)
        case (403, let words?):
            throw GymAddRefusal.notAllowed(words)
        case (409, let words?):
            throw GymAddRefusal.listedAlready(words)
        case (_, let words?):
            throw APIError.rejected(message: words)
        default:
            throw APIError.status(http.statusCode)
        }
    }

    private struct Added: Decodable {
        let id: UUID
    }
}
