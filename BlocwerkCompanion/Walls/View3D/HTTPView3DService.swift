import Foundation

/// The 3D routes for a device key. The key signs only these two calls; the viewer URL they return is what the web
/// view loads, so the key never reaches the web content.
struct HTTPView3DService: View3DService {
    let client: APIClient

    func status(_ wallId: UUID) async throws -> View3DStatus {
        let data = try await client.send(path(wallId), method: "GET")
        return try DocumentDecoder.decode(View3DAvailability.self, from: data).status
    }

    func session(_ wallId: UUID, boulderId: UUID?) async throws -> View3DSession {
        // `{ boulderId }` for a boulder's holds, `{}` for the wall.
        let body = try JSONEncoder().encode(boulderId.map { ["boulderId": WallPaths.id($0)] } ?? [:])
        var request = URLRequest(url: APIClient.url(for: path(wallId) + "/session", on: client.baseURL))
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.identifyApp()
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await client.session.data(
                for: try await client.authorizer.authorize(request), delegate: SameOriginRedirects())
        } catch {
            throw View3DError.offline
        }
        UpdateRequiredSignal.observe(status: (response as? HTTPURLResponse)?.statusCode ?? 0, body: data)
        try await refusal(of: response, data: data)
        return try DocumentDecoder.decode(View3DSession.self, from: data)
    }

    /// The instance's own words for a refused viewer URL (409 not `Ok`, 429 too many live 3D views), shown as they are;
    /// other answers keep the client's errors.
    private func refusal(of response: URLResponse, data: Data) async throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if (200..<300).contains(status) {
            return
        }
        if status == 401 {
            await client.onUnauthorized()
            throw APIError.unauthorized
        }
        if let message = (try? JSONDecoder().decode(MarkRefusal.self, from: data))?.message, !message.isEmpty {
            throw View3DError.refused(message)
        }
        throw APIError.status(status)
    }

    private func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/view3d"
    }
}
