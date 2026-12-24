import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A wall admin's requests to join, as the device routes have them.
@MainActor
struct JoinRequestTests {
    private let wall = UUID()
    private let first = UUID()
    private let second = UUID()

    private func json(_ ids: [UUID]) -> Data {
        let rows = ids.map {
            """
            {"id":"\($0)","name":"Sam","nameIsTheirOwnChoice":true,"accountAgeDays":3,"note":"Hi",
            "createdAt":"2026-12-16T10:00:00.1234567+00:00"}
            """
        }
        return Data("[\(rows.joined(separator: ","))]".utf8)
    }

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPJoinRequestService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPJoinRequestService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    @Test func readsWhoWaits() async throws {
        let body = json([first, second])
        let (service, base) = service { _ in (200, body) }
        let model = JoinRequestsModel(wallId: wall)
        #expect(!model.isShown)
        await model.load(from: service)
        #expect(model.requests?.map(\.id) == [first, second])
        #expect(model.requests?.first?.nameIsTheirOwnChoice == true)
        #expect(model.isShown)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/access-requests/pending")
    }

    @Test func aDecisionSendsItsWordAndTakesTheRequestOff() async throws {
        for decision in [JoinRequestDecision.approve, .approveAsGuest, .decline, .declineAndBlock] {
            let body = json([first, second])
            let left = json([second])
            let isDecided = Mutex(false)
            let (service, base) = service { request in
                if request.httpMethod == "POST" {
                    isDecided.withLock { $0 = true }
                    return (200, Data("{}".utf8))
                }
                return request.url?.lastPathComponent == "blocked" ? (404, Data()) : (200, isDecided.withLock { $0 } ? left : body)
            }
            let model = JoinRequestsModel(wallId: wall)
            await model.load(from: service)
            await model.decide(try #require(model.requests?.first), decision, with: service)
            #expect(model.requests?.map(\.id) == [second])
            #expect(model.message == nil)
            #expect(model.working == nil)
            let sent = try #require(StubURLProtocol.recorded(for: base).last { $0.httpMethod == "POST" })
            #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/access-requests/\(WallPaths.id(first))/decision")
            #expect(try JSONDecoder().decode([String: String].self, from: sent.httpBody ?? Data()) == ["action": "\(decision)"])
        }
    }

    @Test func aRefusalIsShownAndTheListReadAgain() async throws {
        let before = json([first])
        let after = json([])
        let reads = Mutex(0)
        let (service, _) = service { request in
            guard request.httpMethod == "GET" else {
                return (409, Data("{\"message\":\"This request was decided already.\"}".utf8))
            }
            guard request.url?.lastPathComponent == "pending" else {
                return (404, Data())
            }
            return (200, reads.withLock { $0 += 1; return $0 } == 1 ? before : after)
        }
        let model = JoinRequestsModel(wallId: wall)
        await model.load(from: service)
        await model.decide(try #require(model.requests?.first), .approve, with: service)
        #expect(model.requests?.isEmpty == true)
        #expect(model.message == "This request was decided already.")
        // The line stays readable although nobody waits any more.
        #expect(model.isShown)
    }

    @Test func aDecisionThatFailsLeavesTheRequest() async throws {
        let body = json([first])
        let (service, _) = service { $0.httpMethod == "GET" ? (200, body) : (500, Data()) }
        let model = JoinRequestsModel(wallId: wall)
        await model.load(from: service)
        await model.decide(try #require(model.requests?.first), .decline, with: service)
        #expect(model.requests?.map(\.id) == [first])
        #expect(model.message == "The instance could not save this now. Try again later.")
    }

    @Test func blockedAccountsAreListedAndCanBeFreed() async throws {
        let nobody = json([])
        let blocked = Data("[{\"id\":\"\(first)\",\"name\":\"Sam\",\"accountAgeDays\":3,\"blockedAt\":\"2026-12-16T10:00:00+00:00\"}]".utf8)
        let (service, base) = service { request in
            guard request.httpMethod == "GET" else {
                return (200, Data("{}".utf8))
            }
            return (200, request.url?.lastPathComponent == "blocked" ? blocked : nobody)
        }
        let model = JoinRequestsModel(wallId: wall)
        await model.load(from: service)
        #expect(model.isShown)
        #expect(model.canUnblock)
        await model.unblock(try #require(model.blocked.first), with: service)
        #expect(model.blocked.isEmpty)
        #expect(model.message == "Unblocked. This account can ask to join again.")
        let sent = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(sent.httpMethod == "POST")
        #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/access-requests/\(WallPaths.id(first))/unblock")
    }

    @Test func aServerWithoutTheBlockedListStillShowsWhoWaits() async {
        let body = json([first])
        for status in [404, 500] {
            let (service, _) = service { $0.url?.lastPathComponent == "blocked" ? (status, Data()) : (200, body) }
            let model = JoinRequestsModel(wallId: wall)
            await model.load(from: service)
            #expect(model.requests?.map(\.id) == [first])
            #expect(!model.canUnblock)
            #expect(!model.readFailed)
        }
    }

    @Test func aFailedReadOfTheBlockedListKeepsWhatWasRead() async {
        let nobody = json([])
        let blocked = Data("[{\"id\":\"\(first)\",\"name\":\"Sam\",\"accountAgeDays\":3,\"blockedAt\":\"2026-12-16T10:00:00+00:00\"}]".utf8)
        let reads = Mutex(0)
        let (service, _) = service { request in
            guard request.url?.lastPathComponent == "blocked" else {
                return (200, nobody)
            }
            return reads.withLock { $0 += 1; return $0 } == 1 ? (200, blocked) : (500, Data())
        }
        let model = JoinRequestsModel(wallId: wall)
        await model.load(from: service)
        await model.load(from: service)
        #expect(model.blocked.map(\.id) == [first])
        #expect(model.canUnblock)
    }

    /// Public walls switched off, not an admin, or an older server.
    @Test func whereNothingIsOfferedThereIsNoCard() async {
        for status in [403, 404] {
            let (service, _) = service { _ in (status, Data()) }
            let model = JoinRequestsModel(wallId: wall)
            await model.load(from: service)
            #expect(model.requests == nil)
            #expect(!model.isShown)
        }
    }

    @Test func theCardAppearsOnceTheServerHasIt() async {
        let body = json([first])
        let reads = Mutex(0)
        let (service, _) = service { _ in reads.withLock { $0 += 1; return $0 } == 1 ? (404, Data()) : (200, body) }
        let model = JoinRequestsModel(wallId: wall)
        await model.load(from: service)
        #expect(!model.isShown)
        await model.load(from: service)
        #expect(model.isShown)
    }

    @Test func aFailedReadSaysSoAndKeepsWhatWasRead() async {
        let body = json([first])
        let reads = Mutex(0)
        let (service, _) = service { request in
            guard request.url?.lastPathComponent == "pending" else {
                return (404, Data())
            }
            return reads.withLock { $0 += 1; return $0 } == 1 ? (200, body) : (500, Data())
        }
        let model = JoinRequestsModel(wallId: wall)
        await model.load(from: service)
        await model.load(from: service)
        #expect(model.readFailed)
        #expect(model.requests?.map(\.id) == [first])
    }

    @Test func aReportedRequestLeavesThisAdminsListAndStaysOff() async throws {
        let body = json([first, second])
        let (service, _) = service { $0.url?.lastPathComponent == "blocked" ? (404, Data()) : (200, body) }
        let model = JoinRequestsModel(wallId: wall)
        await model.load(from: service)
        let target = ReportTarget(kind: .accessRequest, targetId: first, wallId: wall)
        #expect(target.isReportable)
        let store = ModerationStore { FileManager.default.temporaryDirectory.appending(path: "\(UUID())-\($0).json") }
        let report = ReportModel(target: target) { model.hide(target.targetId) }
        report.reason = .spam
        await report.send(with: nil, store: store)
        #expect(model.requests?.map(\.id) == [first, second])
        await report.send(with: FixtureModerationService(), store: store)
        #expect(report.step == .sent)
        #expect(model.requests?.map(\.id) == [second])
        await model.load(from: service)
        #expect(model.requests?.map(\.id) == [second])
    }

    @Test func aReportedRequestIsSentAndHandledInItsOwnWords() throws {
        let sent = ReportBody(ReportTarget(kind: .accessRequest, targetId: first, wallId: wall), reason: .spam, note: "")
        #expect(sent.kind == "AccessRequest")
        #expect(ReportKind.accessRequest.noun == "request")
        let report = WallReport(
            id: UUID(), wallId: wall, kind: "AccessRequest", targetId: first, targetUserId: nil, targetUserName: nil,
            reason: "Spam", note: nil, snapshot: nil, status: "Open", createdAt: .now, handledAt: nil)
        // The server declines the request when the report is acted on.
        #expect(report.removeLabel == "Decline request")
        #expect(!report.removesContent)
    }

    @Test func theWordsAreTheWebsites() {
        let ages = [0: "account made today", 1: "account 1 day old", 59: "account 59 days old", 60: "account 2 months old"]
        for (days, text) in ages {
            let request = JoinRequest(
                id: first, name: "Sam", nameIsTheirOwnChoice: false, accountAgeDays: days, note: nil, createdAt: .now)
            #expect(request.accountAge == text)
        }
        #expect(JoinRequestsCard.summary(1, readFailed: false) == "1 person wants to join")
        #expect(JoinRequestsCard.summary(3, readFailed: false) == "3 people want to join")
        #expect(JoinRequestsCard.summary(nil, readFailed: true) == "Requests could not be loaded")
    }
}
