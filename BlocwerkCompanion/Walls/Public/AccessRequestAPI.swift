import Foundation

/// Where the signed-in reader stands with a public wall they are not a member of: the server's word, as it sends it
/// (`GET /api/v1/walls/{w}/access-requests`). A word this app does not know is kept and shown as "not available".
enum AccessPhase: Equatable, Sendable {
    case canRequest
    case pending
    /// A decline or a block: the server tells the two apart to nobody, and so does the app.
    case notAccepted
    case alreadyMember
    case notTakingRequests
    case unknown(String)

    init(word: String) {
        self = switch word {
        case "canRequest": .canRequest
        case "pending": .pending
        case "notAccepted": .notAccepted
        case "alreadyMember": .alreadyMember
        case "notTakingRequests": .notTakingRequests
        default: .unknown(word)
        }
    }
}

/// The body of `POST /api/v1/walls/{w}/access-requests`: both fields are optional and left out when empty. The limits
/// (280 and 40 characters, the word filter, five a day, thirty days before a second ask) are the server's: it answers
/// 400 or 429 with a sentence, and the app shows that sentence.
struct AccessRequestBody: Encodable, Equatable, Sendable {
    let note: String?
    let shownName: String?
    /// The reader was shown that the admins see their account's name and address, which then stand for a typed name.
    let showsAccount: Bool?

    init(note: String, shownName: String, showsAccount: Bool = false) {
        self.note = Self.optional(note)
        self.shownName = showsAccount ? nil : Self.optional(shownName)
        self.showsAccount = showsAccount ? true : nil
    }

    private static func optional(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// Why a request was not taken, in the server's own words when it gave some.
enum AccessRequestFailure: Error, Equatable {
    /// 400 or 429, with the server's sentence.
    case refused(String)
    /// 404: the server has public walls switched off, or the wall is not public (now).
    case unavailable
    /// 403: a device paired to a kiosk, which takes no part in Request Access.
    case notFromThisDevice
    case failed
}

/// The device routes of Request Access, as a signed-in reader uses them. Every call is made with the reader's key, to
/// the instance the reader is signed in to.
struct AccessRequestAPI: Sendable {
    let client: APIClient

    /// For the home wall; `nil` where there is nobody to ask: no key, or an instance without public walls.
    @MainActor
    static func home(on instances: InstanceStore) -> AccessRequestAPI? {
        PublicWallsAPI.offersSection(on: instances.active) ? instances.client.map { AccessRequestAPI(client: $0) } : nil
    }

    private struct Answer: Decodable {
        let phase: String
        var account: RequesterAccount? = nil
    }

    static func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/access-requests"
    }

    func state(of wallId: UUID) async throws -> AccessState {
        try await answer(client.response(Self.path(wallId), method: "GET"))
    }

    func request(_ wallId: UUID, _ body: AccessRequestBody) async throws -> AccessState {
        try await answer(client.response(Self.path(wallId), method: "POST", body: JSONEncoder().encode(body)))
    }

    private func answer(_ reply: (Data, HTTPURLResponse)) async throws -> AccessState {
        let (data, http) = reply
        switch http.statusCode {
        case 200..<300:
            guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else {
                throw AccessRequestFailure.failed
            }
            return AccessState(phase: AccessPhase(word: answer.phase), account: answer.account)
        case 401:
            await client.onUnauthorized()
            throw APIError.unauthorized
        case 403:
            throw AccessRequestFailure.notFromThisDevice
        case 404:
            throw AccessRequestFailure.unavailable
        case 400, 429:
            throw AccessRequestFailure.refused(RefusalMessage.read(from: data) ?? "The server did not take the request.")
        default:
            throw AccessRequestFailure.failed
        }
    }
}
