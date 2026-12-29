import Foundation

/// One signed request for the boulder actions, with the instance's refusal turned into a `BoulderActionError`.
extension HTTPBoulderActionService {
    @discardableResult
    func send(
        _ method: String, _ path: String, body: [String: String]? = nil, conflictMeansChanged: Bool = false
    ) async throws -> Data {
        try await sendRaw(
            method, path, body: try body.map { try JSONEncoder().encode($0) }, conflictMeansChanged: conflictMeansChanged)
    }

    /// The same with a JSON body already encoded (the variant links send lists and nulls).
    @discardableResult
    func sendRaw(
        _ method: String, _ path: String, body: Data? = nil, conflictMeansChanged: Bool = false
    ) async throws -> Data {
        var request = URLRequest(url: APIClient.url(for: path, on: client.baseURL))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.identifyApp()
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await client.session.data(
                for: try await client.authorizer.authorize(request), delegate: SameOriginRedirects())
        } catch {
            throw BoulderActionError.offline
        }
        UpdateRequiredSignal.observe(status: (response as? HTTPURLResponse)?.statusCode ?? 0, body: data)
        try await check(response, data: data, conflictMeansChanged: conflictMeansChanged)
        return data
    }

    private func check(_ response: URLResponse, data: Data, conflictMeansChanged: Bool) async throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if (200..<300).contains(status) {
            return
        }
        let message = (try? JSONDecoder().decode(MarkRefusal.self, from: data))?.message
        switch status {
        case 401:
            await client.onUnauthorized()
            throw BoulderActionError.refused("This device was signed out. Sign in again.")
        case 404 where message == nil:
            throw BoulderActionError.notAvailable
        case 409 where conflictMeansChanged:
            throw BoulderActionError.changed(message ?? "The proposal changed meanwhile.")
        default:
            throw BoulderActionError.refused(message ?? "The instance refused this (\(status)).")
        }
    }
}
