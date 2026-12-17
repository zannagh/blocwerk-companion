import Foundation
import Testing
@testable import Blocwerk

/// A wall admin's moderation: the wall's report queue and deleting anyone's comment, as the device routes have them.
@MainActor
struct WallModerationTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let reportId = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!

    private func report(status: String = "Open", kind: String = "Comment") -> String {
        """
        {"id":"\(reportId)","wallId":"\(wall)","wallName":"Home","kind":"\(kind)","targetId":"\(UUID())",
        "targetUserId":"\(UUID())","targetUserName":"Alex","reason":"Offensive","note":"rude","snapshot":"you suck",
        "status":"\(status)","createdAt":"2026-12-16T10:00:00+00:00","handledAt":null,"reporterId":null,"reporterName":null}
        """
    }

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallModerationService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPWallModerationService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    @Test func listsTheWallsOpenReportsWithoutTheReporter() async throws {
        let body = Data("[\(report())]".utf8)
        let (service, base) = service { _ in (200, body) }
        let reports = try await service.reports(wallId: wall, openOnly: true)
        #expect(reports.count == 1)
        #expect(reports[0].reasonLabel == "Offensive or harassment")
        #expect(reports[0].removesContent)
        #expect(reports[0].isOpen)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/reports")
        #expect(request.url?.query() == "status=open")
    }

    @Test func aBoulderOrPersonReportOnlyMarksItHandled() throws {
        let person = try DocumentDecoder.decode(WallReport.self, from: Data(report(kind: "Person").utf8))
        #expect(!person.removesContent)
        let boulder = try DocumentDecoder.decode(WallReport.self, from: Data(report(kind: "Boulder").utf8))
        #expect(!boulder.removesContent)
    }

    @Test func removeAndDismissPostToTheReportThenReadTheListAgain() async throws {
        let open = Data("[\(report())]".utf8)
        let handled = Data(report(status: "Removed").utf8)
        let (service, base) = service { request in
            request.httpMethod == "POST" ? (200, handled) : (200, request.url?.path().hasSuffix("reports") == true ? open : Data("[]".utf8))
        }
        let model = WallReportsModel(wallId: wall)
        await model.load(from: service)
        #expect(model.openCount == 1)
        await model.remove(try #require(model.reports?.first), with: service)
        await model.dismiss(try #require(model.reports?.first), with: service)
        let paths = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
        let reportPath = "/api/v1/walls/\(wall.uuidString.lowercased())/reports/\(reportId.uuidString.lowercased())"
        #expect(paths.contains("POST \(reportPath)/remove"))
        #expect(paths.contains("POST \(reportPath)/dismiss"))
        #expect(paths.filter { $0.hasPrefix("GET") }.count == 3)
        #expect(model.failure == nil)
    }

    @Test func aRefusalIsShownAndTheListKept() async throws {
        let open = Data("[\(report())]".utf8)
        let (service, _) = service { request in
            request.httpMethod == "POST" ? (403, Data(#"{"message":"Only admins can do this."}"#.utf8)) : (200, open)
        }
        let model = WallReportsModel(wallId: wall)
        await model.load(from: service)
        await model.dismiss(try #require(model.reports?.first), with: service)
        #expect(model.failure == "Only admins can do this.")
        #expect(model.reports?.count == 1)
    }

    @Test func anAdminDeletesAnyCommentOnTheWallRoute() async throws {
        let comment = UUID()
        let (service, base) = service { _ in (204, Data()) }
        try await service.deleteComment(wallId: wall, commentId: comment)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.httpMethod == "DELETE")
        #expect(request.url?.path() == "/api/v1/walls/\(wall.uuidString.lowercased())/comments/\(comment.uuidString.lowercased())")
    }

    @Test func a404IsNeverTakenAsDeletedAndARefusalThrows() async throws {
        // The route also answers 404 to a caller who is no longer on the wall.
        let (gone, _) = service { _ in (404, Data(#"{"message":"Comment not found"}"#.utf8)) }
        await #expect(throws: APIError.rejected(message: "Comment not found")) {
            try await gone.deleteComment(wallId: wall, commentId: UUID())
        }
        let (refused, _) = service { _ in (403, Data(#"{"message":"Only admins can do this."}"#.utf8)) }
        await #expect(throws: APIError.rejected(message: "Only admins can do this.")) {
            try await refused.deleteComment(wallId: wall, commentId: UUID())
        }
    }

    @Test func theDemosProblemMailGoesToSupportWithTheLink() throws {
        let page = URL(string: "https://blocwerk.app/walls/w/boulders/b")!
        let url = try #require(ProblemMail.url(about: page, what: "boulder"))
        let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(parts.scheme == "mailto")
        #expect(parts.path == "info@blocwerk.app")
        #expect(parts.queryItems?.first { $0.name == "subject" }?.value == "Report a problem: boulder")
        #expect(parts.queryItems?.first { $0.name == "body" }?.value?.contains(page.absoluteString) == true)
    }

    private func decoded(_ status: String = "Open") throws -> WallReport {
        try DocumentDecoder.decode(WallReport.self, from: Data(report(status: status).utf8))
    }

    @Test func aRefusedRemoveReadsTheListAgainAndKeepsTheRefusal() async throws {
        let handled = try decoded()
        let service = GatedWallModeration(first: [handled], later: [])
        let model = WallReportsModel(wallId: wall)
        let loading = Task { await model.load(from: service) }
        await service.firstIsWaiting()
        service.releaseFirst()
        await loading.value
        #expect(model.reports?.count == 1)
        await model.remove(handled, with: service)
        #expect(model.reports?.isEmpty == true)
        #expect(model.failure == "Report not found")
    }

    @Test func aSupersededLoadDoesNotWin() async throws {
        let stale = try decoded()
        let service = GatedWallModeration(first: [stale], later: [])
        let model = WallReportsModel(wallId: wall)
        let slow = Task { await model.load(from: service) }
        await service.firstIsWaiting()
        model.showsAll = true
        await model.load(from: service)
        service.releaseFirst()
        await slow.value
        #expect(model.reports?.isEmpty == true)
        #expect(model.failure == nil)
    }
}

