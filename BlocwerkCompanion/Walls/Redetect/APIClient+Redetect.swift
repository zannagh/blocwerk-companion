import Foundation

/// The hold editor's re-detect (`/api/v1/walls/{w}/panels/{p}/redetect`): start a plan, poll it, apply the accepted
/// cards, or discard it. A refusal (busy, a gone plan or panel, another apply running) keeps the instance's words.
extension APIClient {
    static func redetectPath(_ wallId: UUID, panelId: UUID, _ rest: String = "") -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/panels/\(WallPaths.id(panelId))/redetect\(rest)"
    }

    /// Whether the instance has re-detect switched on; nil when it did not say (an older instance, no connection).
    func offersRedetect(_ wallId: UUID, panelId: UUID) async -> Bool? {
        let answer: RedetectAvailable? = try? await worded("GET", Self.redetectPath(wallId, panelId: panelId))
        return answer?.available
    }

    func startRedetect(_ wallId: UUID, panelId: UUID) async throws -> RedetectState {
        try await worded("POST", Self.redetectPath(wallId, panelId: panelId))
    }

    /// The plan's state, and how long the instance asks to wait before the next poll (`Retry-After`), if it says.
    func redetect(_ wallId: UUID, panelId: UUID, planId: UUID) async throws -> (RedetectState, Duration?) {
        let path = Self.redetectPath(wallId, panelId: panelId, "/\(WallPaths.id(planId))")
        let (data, http) = try await response(path, method: "GET")
        // Kept between 1 and 30 seconds: a 0 would poll in a loop, a large one would outlast the overall limit.
        let wait = http.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init).map { Duration.seconds(min(max($0, 1), 30)) }
        if http.statusCode == 429 {
            return (RedetectState(planId: planId, state: "Running", plan: nil, message: nil), wait ?? .seconds(5))
        }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401 {
                await onUnauthorized()
                throw APIError.unauthorized
            }
            throw RefusalMessage.read(from: data).map { APIError.rejected(message: $0) } ?? APIError.status(http.statusCode)
        }
        return (try DocumentDecoder.decode(RedetectState.self, from: data), wait)
    }

    /// Applies the accepted cards; the list is always sent, an empty one applies nothing.
    func applyRedetect(_ wallId: UUID, panelId: UUID, planId: UUID, accepted: [String]) async throws -> RedetectSummary {
        try await worded("POST", Self.redetectPath(wallId, panelId: panelId, "/\(WallPaths.id(planId))/apply"), body: ["accepted": accepted])
    }

    func discardRedetect(_ wallId: UUID, panelId: UUID, planId: UUID) async {
        _ = try? await response(Self.redetectPath(wallId, panelId: panelId, "/\(WallPaths.id(planId))"), method: "DELETE")
    }
}
