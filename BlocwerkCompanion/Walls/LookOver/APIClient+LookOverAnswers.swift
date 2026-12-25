import Foundation

/// Answering one finding, taking an answer back, and finishing the look-over (`/api/walls/{w}/look-over/…`). Each
/// answers the look-over's state; a refusal (409: answered meanwhile, other boulders use the hold by now) throws
/// `APIError.rejected` with the instance's sentence.
extension APIClient {
    static func lookOverPicturePath(_ wallId: UUID, findingId: UUID, view: UpdateCropView) -> String {
        lookOverPath(wallId, "findings/\(WallPaths.id(findingId))/\(view.rawValue)")
    }

    @discardableResult
    func answerFinding(_ wallId: UUID, findingId: UUID, _ body: LookOverAnswerBody) async throws -> WallLookOver? {
        try await lookOverWrite(Self.lookOverPath(wallId, "findings/\(WallPaths.id(findingId))/answer"), body: JSONEncoder().encode(body))
    }

    @discardableResult
    func undoFinding(_ wallId: UUID, findingId: UUID) async throws -> WallLookOver? {
        try await lookOverWrite(Self.lookOverPath(wallId, "findings/\(WallPaths.id(findingId))/undo"), body: nil)
    }

    @discardableResult
    func finishLookOver(_ wallId: UUID, leaveOpen: Bool) async throws -> WallLookOver? {
        try await lookOverWrite(Self.lookOverPath(wallId, "finish"), body: JSONEncoder().encode(["leaveOpen": leaveOpen]))
    }

    private func lookOverWrite(_ path: String, body: Data?) async throws -> WallLookOver? {
        let (data, http) = try await response(path, method: "POST", body: body)
        switch http.statusCode {
        case 200..<300:
            // Written either way; the state is only a hint (an older server may answer less).
            return try? DocumentDecoder.decode(WallLookOver.self, from: data)
        case 401:
            await onUnauthorized()
            throw APIError.unauthorized
        case 500...:
            // A broken answer says nothing about whether it was written.
            throw APIError.status(http.statusCode)
        default:
            if let message = RefusalMessage.read(from: data) {
                throw APIError.rejected(message: message)
            }
            throw APIError.status(http.statusCode)
        }
    }
}
