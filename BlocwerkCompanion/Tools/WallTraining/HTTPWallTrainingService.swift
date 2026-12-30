import Foundation

/// Wall Training over the device-key routes, signed by the instance's API client. The upload is the web form's
/// multipart body with the photo in `photo`.
struct HTTPWallTrainingService: WallTrainingService {
    let client: APIClient

    static let root = "/api/v1/me/wall-training"

    static func projectPath(_ id: UUID, _ rest: String = "") -> String {
        "\(root)/projects/\(WallPaths.id(id))\(rest)"
    }

    func overview() async throws -> TrainingOverview {
        try await decode(Self.root, method: "GET")
    }

    func readNotice(version: Int) async throws {
        _ = try await send("\(Self.root)/notice", method: "POST", body: try JSONEncoder().encode(["version": version]))
    }

    func upload(_ jpeg: Data) async throws -> UUID {
        let boundary = MultipartBody.newBoundary()
        let created: TrainingCreated = try await decode(
            "\(Self.root)/projects", method: "POST", body: Self.multipart(jpeg, boundary: boundary),
            contentType: "multipart/form-data; boundary=\(boundary)")
        return created.id
    }

    func project(_ id: UUID) async throws -> TrainingProject {
        try await decode(Self.projectPath(id), method: "GET")
    }

    func rename(_ id: UUID, title: String) async throws -> TrainingProject {
        try await decode(Self.projectPath(id), method: "PATCH", body: try JSONEncoder().encode(["title": title]))
    }

    func saveRights(_ id: UUID, _ rights: TrainingRights) async throws -> TrainingProject {
        try await decode(Self.projectPath(id, "/rights"), method: "PUT", body: try JSONEncoder().encode(rights))
    }

    func delete(_ id: UUID) async throws {
        _ = try await send(Self.projectPath(id), method: "DELETE")
    }

    func recognition(_ id: UUID, attempt: UUID?, since: Int?) async throws -> RecognitionAnswer? {
        try await client.recognition(.training(id), attempt: attempt, since: since)
    }

    func preview(_ id: UUID) async throws -> Data {
        try await send(Self.projectPath(id, "/preview"), method: "GET")
    }

    func versions(_ id: UUID) async throws -> [TrainingVersion] {
        try await decode(Self.projectPath(id, "/versions"), method: "GET")
    }

    func editAgain(_ id: UUID) async throws -> TrainingProject {
        try await decode(Self.projectPath(id, "/edit-again"), method: "POST")
    }

    func withdraw(_ id: UUID) async throws -> TrainingProject {
        try await decode(Self.projectPath(id, "/withdraw"), method: "POST")
    }

    func draft(_ id: UUID) async throws -> TrainingDraft {
        try await decode(Self.projectPath(id, "/draft"), method: "GET")
    }

    func saveDraft(_ id: UUID, _ save: TrainingDraftSave) async throws -> TrainingSaved {
        try await decode(Self.projectPath(id, "/draft"), method: "PUT", body: try JSONEncoder().encode(save))
    }

    func saveAreas(_ id: UUID, _ save: TrainingAreasSave) async throws -> TrainingSaved {
        try await decode(Self.projectPath(id, "/areas"), method: "PUT", body: try JSONEncoder().encode(save))
    }

    func detectAgain(_ id: UUID) async throws {
        _ = try await send(Self.projectPath(id, "/detect-again"), method: "POST")
    }

    func check(_ id: UUID, everyHold: Bool) async throws -> TrainingCheck {
        try await decode(Self.projectPath(id, "/confirm-check?wholeImageChecked=\(everyHold)"), method: "GET")
    }

    func confirm(_ id: UUID, stamp: Int) async throws -> TrainingConfirmed {
        try await decode(Self.projectPath(id, "/confirm"), method: "POST", body: try JSONEncoder().encode(["stamp": stamp]))
    }

    /// The web form's body: one part, `photo`, as a JPEG file.
    static func multipart(_ jpeg: Data, boundary: String) -> Data {
        var body = Data("--\(boundary)\r\n".utf8)
        body.append(Data("Content-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8))
        body.append(jpeg)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        return body
    }

    func decode<T: Decodable>(
        _ path: String, method: String, body: Data? = nil, contentType: String = "application/json"
    ) async throws -> T {
        try DocumentDecoder.decode(T.self, from: try await send(path, method: method, body: body, contentType: contentType))
    }

    /// The answer's bytes, or the instance's `{ message }` as `APIError.rejected` (400, 403, 409).
    func send(_ path: String, method: String, body: Data? = nil, contentType: String = "application/json") async throws -> Data {
        let (data, http) = try await client.response(path, method: method, body: body, contentType: contentType)
        if http.statusCode == 401 {
            await client.onUnauthorized()
            throw APIError.unauthorized
        }
        if http.statusCode == 429 {
            throw APIError.rateLimited(retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
        }
        if (200..<300).contains(http.statusCode) {
            return data
        }
        if let message = RefusalMessage.read(from: data) {
            throw APIError.rejected(message: message)
        }
        throw APIError.status(http.statusCode)
    }
}
