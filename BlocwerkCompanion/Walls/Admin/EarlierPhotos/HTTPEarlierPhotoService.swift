import Foundation

/// The routes of the earlier photos with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPEarlierPhotoService: EarlierPhotoService {
    let client: APIClient

    func photos(wallId: UUID) async throws -> [EarlierPhoto]? {
        let (data, http) = try await client.response(Self.path(wallId), method: "GET")
        switch http.statusCode {
        case 200..<300:
            return try DocumentDecoder.decode([EarlierPhoto].self, from: data)
        case 401:
            await client.onUnauthorized()
            throw APIError.unauthorized
        case 403, 404:
            return nil
        default:
            throw APIError.status(http.statusCode)
        }
    }

    func remove(wallId: UUID, _ photo: EarlierPhoto) async throws -> EarlierPhotoRemoval {
        try await client.worded("DELETE", "\(Self.path(wallId))/\(photo.kind)/\(WallPaths.id(photo.id))")
    }

    static func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/earlier-photos"
    }
}
