import Foundation

extension APIClient {
    /// A call whose refusals (400, 403, 404, 409) carry `{ message }`: the message is thrown as `rejected`.
    func worded<Response: Decodable>(_ method: String, _ path: String, body: (any Encodable)? = nil) async throws -> Response {
        let data = try body.map { try JSONEncoder().encode($0) }
        let (answer, http) = try await response(path, method: method, body: data)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        guard (200..<300).contains(http.statusCode) else {
            if let message = RefusalMessage.read(from: answer) {
                throw APIError.rejected(message: message)
            }
            throw APIError.status(http.statusCode)
        }
        return try DocumentDecoder.decode(Response.self, from: answer)
    }
}
