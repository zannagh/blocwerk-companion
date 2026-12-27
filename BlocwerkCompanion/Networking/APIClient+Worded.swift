import Foundation

extension APIClient {
    /// A call whose refusals (400, 403, 404, 409) carry `{ message }`: the message is thrown as `rejected`; 429 is `rateLimited`.
    func worded<Response: Decodable>(
        _ method: String, _ path: String, body: (any Encodable)? = nil, timeout: TimeInterval? = nil
    ) async throws -> Response {
        try DocumentDecoder.decode(Response.self, from: try await wordedData(method, path, body: body, timeout: timeout))
    }

    /// The same for a call that answers without a body (204).
    func wordedAction(_ method: String, _ path: String, body: (any Encodable)? = nil) async throws {
        _ = try await wordedData(method, path, body: body)
    }

    private func wordedData(
        _ method: String, _ path: String, body: (any Encodable)?, timeout: TimeInterval? = nil
    ) async throws -> Data {
        let data = try body.map { try JSONEncoder().encode($0) }
        let (answer, http) = try await response(path, method: method, body: data, timeout: timeout)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 429 {
                throw APIError.rateLimited(retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
            }
            if let message = RefusalMessage.read(from: answer) {
                throw APIError.rejected(message: message)
            }
            throw APIError.status(http.statusCode)
        }
        return answer
    }
}
