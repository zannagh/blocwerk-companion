import Foundation

struct APIHealthService: HealthService {
    static let optInPath = "/api/v1/me/health"
    static let ratingsCountPath = "/api/v1/me/health/ratings-count"

    let client: APIClient
    /// What this iPhone remembers belongs to one account of one instance.
    let accountId: UUID

    static func timePath(_ id: UUID) -> String {
        "\(ActivityPaths.activity(id))/time"
    }

    static func syncPath(since: Date) -> String {
        "\(ActivityPaths.activities)/sync?since=\(since.formatted(.iso8601))"
    }

    var partition: String { HealthMemory.partition(instance: client.baseURL, account: accountId) }
    var instanceKey: String { WallCaches.partition(for: client.baseURL) }

    func optIn() async throws -> HealthOptIn? {
        try await client.getOptional(Self.optInPath)
    }

    func setOptIn(_ enabled: Bool) async throws -> HealthOptIn {
        let body = try JSONEncoder().encode(HealthOptInRequest(enabled: enabled))
        return try DocumentDecoder.decode(HealthOptIn.self, from: try await client.send(Self.optInPath, method: "PUT", body: body))
    }

    func setRatingsCount(_ enabled: Bool) async throws -> HealthOptIn {
        let body = try JSONEncoder().encode(HealthOptInRequest(enabled: enabled))
        return try DocumentDecoder.decode(HealthOptIn.self, from: try await client.send(Self.ratingsCountPath, method: "PUT", body: body))
    }

    func activities(since: Date) async throws -> [HealthSyncActivity] {
        let page: HealthSyncPage = try await client.getDocument(Self.syncPath(since: since))
        return page.activities
    }

    func setTime(_ update: HealthTimeUpdate) async throws -> HealthSendResult {
        let body = try JSONEncoder().encode(HealthTimeBody(update))
        let (data, http) = try await client.response(Self.timePath(update.activityId), method: "PUT", body: body)
        switch http.statusCode {
        case 200..<300: return .saved
        case 409: return .refused((try? JSONDecoder().decode(HealthRefusal.self, from: data))?.reason ?? "")
        case 400, 404: return .refused("")
        case 401: throw APIError.unauthorized
        default: throw APIError.status(http.statusCode)
        }
    }

    func clearTime(_ activityId: UUID) async throws {
        try await client.send(Self.timePath(activityId), method: "DELETE")
    }

    func hasActivity(_ id: UUID) async throws -> Bool {
        let detail: ActivityDetail? = try await client.getOptional(ActivityPaths.activity(id))
        return detail != nil
    }

    func openSessionStart() async throws -> Date? {
        try await client.liveSession()?.startedAt
    }
}
