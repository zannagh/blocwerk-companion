import Foundation

extension APIClient {
    /// Reads something only some readers and servers have: nil for 403 (no admin) and 404 (an older server, or no such
    /// wall), so the screen leaves its card out.
    func offered<Response: Decodable>(_ path: String) async throws -> Response? {
        let (data, http) = try await response(path, method: "GET")
        switch http.statusCode {
        case 200..<300:
            return try DocumentDecoder.decode(Response.self, from: data)
        case 401:
            await onUnauthorized()
            throw APIError.unauthorized
        case 403, 404:
            return nil
        default:
            throw APIError.status(http.statusCode)
        }
    }
}
