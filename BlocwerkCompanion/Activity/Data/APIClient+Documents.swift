import Foundation

extension APIClient {
    /// A GET decoded with the server's date formats (`DocumentDecoder`); nil on a 404.
    func getOptional<Response: Decodable>(_ path: String, as type: Response.Type = Response.self) async throws -> Response? {
        do {
            return try DocumentDecoder.decode(Response.self, from: try await send(path, method: "GET"))
        } catch APIError.status(404) {
            return nil
        }
    }

    func getDocument<Response: Decodable>(_ path: String, as type: Response.Type = Response.self) async throws -> Response {
        try DocumentDecoder.decode(Response.self, from: try await send(path, method: "GET"))
    }

    @discardableResult
    func postDocument<Body: Encodable>(_ path: String, body: Body) async throws -> Data {
        try await send(path, method: "POST", body: JSONEncoder().encode(body))
    }
}
