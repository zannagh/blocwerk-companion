import Foundation

struct APIPublicWallNoticeService: PublicWallNoticeService {
    static let path = "/api/v1/me/public-wall-notice"

    let client: APIClient

    func notice() async throws -> PublicWallNotice? {
        do {
            let data = try await client.send(Self.path, method: "GET")
            // 204: nothing to tell.
            return data.isEmpty ? nil : try DocumentDecoder.decode(PublicWallNotice.self, from: data)
        } catch APIError.status(404) {
            return nil
        }
    }

    func markSeen(asOf: String) async throws {
        try await client.send(Self.path + "/seen", method: "POST", body: JSONEncoder().encode(["asOf": asOf]))
    }
}
