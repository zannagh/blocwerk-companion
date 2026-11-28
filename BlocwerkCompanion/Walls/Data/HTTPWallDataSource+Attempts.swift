import Foundation

/// The reader's own attempts on a wall (`GET /api/v1/me/attempts?wallId=`, any personal key), the last answer kept
/// for offline like the index and the marks.
extension HTTPWallDataSource: MyAttemptsSource {
    func myAttempts(wallId: UUID) async throws -> [AttemptRecord] {
        let key = "attempts-\(WallPaths.id(wallId)).json"
        var parts = URLComponents(url: client.baseURL.appending(path: "/api/v1/me/attempts"), resolvingAgainstBaseURL: false)
        parts?.queryItems = [URLQueryItem(name: "wallId", value: WallPaths.id(wallId))]
        guard let url = parts?.url else {
            return []
        }
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let data: Data
        do {
            let authorized = try await client.authorizer.authorize(request)
            let (body, response) = try await client.session.data(for: authorized, delegate: SameOriginRedirects())
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 401 {
                await client.onUnauthorized()
                throw WallDataError.unauthorized
            }
            guard (200..<300).contains(status) else {
                throw WallDataError.http(status)
            }
            data = body
            store.save(body, for: key)
        } catch let error as URLError where error.code != .cancelled {
            guard let saved = store.data(for: key) else {
                throw error
            }
            data = saved
        }
        return try DocumentDecoder.decode([AttemptRecord].self, from: data)
    }
}
