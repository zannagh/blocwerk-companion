import Foundation

/// The moderation routes with the device key: `POST /api/v1/reports` and `/api/v1/me/blocks`. A refusal's
/// `{ message }` comes back as `APIError.rejected`.
struct HTTPModerationService: ModerationService {
    let client: APIClient

    private struct Filed: Decodable {
        let id: UUID
    }

    func report(_ target: ReportTarget, reason: ReportReason, note: String) async throws {
        let _: Filed = try await client.worded("POST", Self.reportsPath, body: ReportBody(target, reason: reason, note: note))
    }

    func blocks() async throws -> [BlockedPerson] {
        try await client.worded("GET", Self.blocksPath)
    }

    func block(_ userId: UUID) async throws -> BlockedPerson {
        try await client.worded("PUT", Self.blockPath(userId))
    }

    func unblock(_ userId: UUID) async throws {
        let (data, http) = try await client.response(Self.blockPath(userId), method: "DELETE")
        if http.statusCode == 401 {
            await client.onUnauthorized()
            throw APIError.unauthorized
        }
        guard (200..<300).contains(http.statusCode) else {
            throw RefusalMessage.read(from: data).map { APIError.rejected(message: $0) } ?? APIError.status(http.statusCode)
        }
    }

    static let reportsPath = "/api/v1/reports"
    static let blocksPath = "/api/v1/me/blocks"

    static func blockPath(_ userId: UUID) -> String {
        "\(blocksPath)/\(WallPaths.id(userId))"
    }
}
