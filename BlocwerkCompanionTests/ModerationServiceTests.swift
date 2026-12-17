import Foundation
import Testing
@testable import Blocwerk

/// The moderation routes as the server's device API has them: `POST /api/v1/reports` and `/api/v1/me/blocks`.
struct ModerationServiceTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let comment = UUID(uuidString: "745CF9E7-78CD-40B7-BC70-6CE9F2E76E8E")!
    private let person = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-0000000000AA")!

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPModerationService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPModerationService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    private func json(_ data: Data?) throws -> [String: Any] {
        let bytes = try #require(data)
        let object = try JSONSerialization.jsonObject(with: bytes)
        return try #require(object as? [String: Any])
    }

    @Test func aReportPostsKindTargetWallReasonAndNote() async throws {
        let (service, base) = service { _ in (201, Data(#"{"id":"\#(UUID().uuidString)","status":"Open"}"#.utf8)) }
        let target = ReportTarget(kind: .comment, targetId: comment, wallId: wall, author: ReportAuthor(id: person, name: "Alex"))
        try await service.report(target, reason: .privateData, note: "  my phone number  ")
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/api/v1/reports")
        let body = try json(request.httpBody)
        #expect(body["kind"] as? String == "Comment")
        #expect(body["targetId"] as? String == comment.uuidString)
        #expect(body["wallId"] as? String == wall.uuidString)
        #expect(body["reason"] as? String == "PrivateData")
        #expect(body["note"] as? String == "my phone number")
    }

    @Test func anEmptyNoteIsLeftOutAndALongOneIsCut() throws {
        let target = ReportTarget(kind: .boulder, targetId: comment, wallId: wall)
        let empty = try json(JSONEncoder().encode(ReportBody(target, reason: .spam, note: " \n ")))
        #expect(empty["note"] == nil)
        let long = ReportBody(target, reason: .other, note: String(repeating: "a", count: 600))
        #expect(long.note?.count == ReportBody.noteLimit)
    }

    @Test func thePickableReasonsLeaveOutTheInstancesBlockedReason() {
        #expect(ReportReason.pickable.map(\.rawValue) == ["Offensive", "Sexual", "Violence", "Spam", "PrivateData", "Other"])
        #expect(ReportReason(rawValue: "Blocked")?.label == "Blocked by someone (filed for the operator)")
    }

    @Test func aRefusalComesBackWithTheInstancesSentence() async throws {
        let (service, _) = service { _ in (429, Data(#"{"message":"You can send at most 20 reports a day."}"#.utf8)) }
        let target = ReportTarget(kind: .comment, targetId: comment, wallId: wall)
        await #expect(throws: APIError.rejected(message: "You can send at most 20 reports a day.")) {
            try await service.report(target, reason: .spam, note: "")
        }
    }

    @Test func listsBlocksAndPutsAndDeletesOne() async throws {
        let entry = #"{"userId":"\#(person.uuidString.lowercased())","name":"Alex","blockedAt":"2026-12-16T10:00:00.5+00:00"}"#
        let (service, base) = service { request in
            switch request.httpMethod {
            case "GET": (200, Data("[\(entry)]".utf8))
            case "PUT": (200, Data(entry.utf8))
            default: (204, Data())
            }
        }
        #expect(try await service.blocks().map(\.name) == ["Alex"])
        #expect(try await service.block(person).userId == person)
        try await service.unblock(person)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map { $0.httpMethod ?? "" } == ["GET", "PUT", "DELETE"])
        #expect(requests[1].url?.path() == "/api/v1/me/blocks/\(person.uuidString.lowercased())")
        #expect(requests[2].url?.path() == "/api/v1/me/blocks/\(person.uuidString.lowercased())")
    }

    @Test func anUnblockRefusalThrows() async {
        let (service, _) = service { _ in (403, Data(#"{"message":"Kiosk tablets cannot block."}"#.utf8)) }
        await #expect(throws: APIError.rejected(message: "Kiosk tablets cannot block.")) {
            try await service.unblock(person)
        }
    }
}
