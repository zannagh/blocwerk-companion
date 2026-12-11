import Foundation

/// The update review and Apply over the machine API (`/api/walls/{w}/refresh/{r}/…`, server `docs/automation-api.md`;
/// a linked device key is a writable personal key). A refusal with a sentence of its own throws `APIError.rejected`;
/// a 404 is always `APIError.status(404)` (the run is not waiting for its review, or the instance has no such route).
extension APIClient {
    static func refreshPath(_ wallId: UUID, _ runId: UUID, _ rest: String = "") -> String {
        "/api/walls/\(WallPaths.id(wallId))/refresh/\(WallPaths.id(runId))" + (rest.isEmpty ? "" : "/\(rest)")
    }

    /// The picture of a review item; the key is percent-encoded, as it may carry any character the server chose.
    static func reviewCropPath(_ runId: UUID, key: String, view: UpdateCropView) -> String {
        let safe = key.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(CharacterSet(charactersIn: "-_"))) ?? key
        return "/api/refreshes/\(WallPaths.id(runId))/review/\(safe)/\(view.rawValue)"
    }

    func updateReview(_ wallId: UUID, runId: UUID) async throws -> UpdateReview {
        try DocumentDecoder.decode(UpdateReview.self, from: try await refreshCall(Self.refreshPath(wallId, runId, "review")))
    }

    func updateSummary(_ wallId: UUID, runId: UUID) async throws -> RefreshSummaryRead {
        try DocumentDecoder.decode(RefreshSummaryRead.self, from: try await refreshCall(Self.refreshPath(wallId, runId, "summary")))
    }

    /// Sends answers in order. 202 and 409 both carry what was saved; only another refusal throws.
    func answerReview(_ wallId: UUID, runId: UUID, _ answers: [ReviewAnswerItem]) async throws -> ReviewAnswered {
        let body = try JSONEncoder().encode(ReviewAnswersBody(answers: answers))
        return try await reviewWrite(Self.refreshPath(wallId, runId, "review/answers"), body: body)
    }

    func acceptReviewGroup(_ wallId: UUID, runId: UUID, group: ReviewGroup, panelId: UUID?) async throws -> ReviewAnswered {
        let body = try JSONEncoder().encode(ReviewAcceptBody(group: group, panelId: panelId))
        return try await reviewWrite(Self.refreshPath(wallId, runId, "review/accept"), body: body)
    }

    func applyUpdate(_ wallId: UUID, runId: UUID, decisionsVersion: String) async throws -> UpdateApplyOutcome {
        let body = try JSONEncoder().encode(["decisionsVersion": decisionsVersion])
        let (data, http) = try await response(Self.refreshPath(wallId, runId, "apply"), method: "POST", body: body)
        if http.statusCode == 409, let refusal = try? JSONDecoder().decode(UpdateApplyRefusal.self, from: data) {
            return .refused(
                message: refusal.error ?? Self.applyRefused,
                currentVersion: refusal.currentDecisionsVersion,
                status: refusal.status)
        }
        _ = try await checked(data, http)
        return .accepted
    }

    /// Starts the check against this visit's new 3D model when it is due; true while it runs.
    func recheckUpdate(_ wallId: UUID, runId: UUID) async throws -> Bool {
        let data = try await refreshCall(Self.refreshPath(wallId, runId, "recheck"), method: "POST")
        return (try? JSONDecoder().decode([String: Bool].self, from: data))?["pending"] ?? false
    }

    func discardUpdate(_ wallId: UUID, runId: UUID) async throws {
        _ = try await refreshCall(Self.refreshPath(wallId, runId), method: "DELETE")
    }

    static let applyRefused = "The update changed since you checked it. Look at what Apply does now and apply again."

    private func reviewWrite(_ path: String, body: Data) async throws -> ReviewAnswered {
        let (data, http) = try await response(path, method: "POST", body: body)
        if http.statusCode == 409, let stopped = try? DocumentDecoder.decode(ReviewAnswered.self, from: data), stopped.failedKey != nil {
            return stopped
        }
        return try DocumentDecoder.decode(ReviewAnswered.self, from: try await checked(data, http))
    }

    private func refreshCall(_ path: String, method: String = "GET") async throws -> Data {
        let (data, http) = try await response(path, method: method)
        return try await checked(data, http)
    }

    /// The answer's body when it succeeded; otherwise the refusal as an error, with the instance's sentence when it gave one.
    private func checked(_ data: Data, _ http: HTTPURLResponse) async throws -> Data {
        switch http.statusCode {
        case 200..<300:
            return data
        case 401:
            await onUnauthorized()
            throw APIError.unauthorized
        case 429:
            throw APIError.rateLimited(retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
        case 404:
            throw APIError.status(404)
        default:
            if let message = RefusalMessage.read(from: data) {
                throw APIError.rejected(message: message)
            }
            throw APIError.status(http.statusCode)
        }
    }
}
