import Foundation
import Testing
@testable import Blocwerk

struct HistoryTests {
    private let wall = UUID()
    private let boulder = UUID()

    private func mark(_ action: MarkAction) -> QueuedMark {
        QueuedMark(wallId: wall, boulderId: boulder, action: action)
    }

    private func record(_ type: String, minutesAgo: Double, requestId: UUID? = nil) -> AttemptRecord {
        AttemptRecord(
            id: UUID(), boulderId: boulder, type: type, timestamp: Date.now.addingTimeInterval(-minutesAgo * 60),
            notes: nil, clientRequestId: requestId)
    }

    @Test func mergesWaitingAndLoggedGoesNewestFirst() {
        let old = record("Attempt", minutesAgo: 60)
        let sent = record("Send", minutesAgo: 30)
        let waiting = mark(.logAttempt(type: .flash, requestId: UUID(), at: .now))
        let entries = HistoryEntry.merge(logged: [old, sent], waiting: [waiting, mark(.deleteAttempt(id: old.id))])
        #expect(entries.map(\.type) == [.flash, .send])
        #expect(entries.map(\.isWaiting) == [true, false])
        #expect(entries.allSatisfy { $0.canDelete })
    }

    @Test func aJustAppliedGoIsShownOnceAndNotYetDeletable() {
        let requestId = UUID()
        let applied = mark(.logAttempt(type: .send, requestId: requestId, at: .now))
        let logged = record("Send", minutesAgo: 0, requestId: requestId)
        let entries = HistoryEntry.merge(logged: [logged], waiting: [], applied: [applied])
        #expect(entries.count == 1)
        #expect(entries[0].isWaiting == false && entries[0].canDelete == false)
        // Once the wall is read again, the instance's own row (deletable) takes over.
        #expect(HistoryEntry.merge(logged: [logged], waiting: []).map(\.canDelete) == [true])
    }

    @Test func deletesUseTheDocumentedRoutes() {
        let id = UUID()
        let attempt = MarkRequest(mark(.deleteAttempt(id: id)))
        #expect(attempt.method == "DELETE" && attempt.path == "/api/v1/me/attempts/\(WallPaths.id(id))")
        #expect(MarkRequest(mark(.deleteComment(id: id))).path == "/api/v1/me/comments/\(WallPaths.id(id))")
        // Something already gone counts as deleted; a 404 on a write is still a refusal.
        #expect(HTTPMarkWriter.outcome(status: 404, body: Data(), isDelete: true) == .applied)
        #expect(HTTPMarkWriter.outcome(status: 204, body: Data(), isDelete: true) == .applied)
        #expect(HTTPMarkWriter.outcome(status: 404, body: Data()) != .applied)
    }

    @Test func readsTheReadersAttempts() async throws {
        let body = """
            [{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","boulderId":"\(WallPaths.id(boulder))","type":"Flash",
              "timestamp":"2026-11-28T05:01:02.1234567+00:00","notes":null,"clientRequestId":null,"activityId":null}]
            """
        let (session, base) = StubURLProtocol.session { _ in (200, Data(body.utf8)) }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let http = HTTPWallDataSource(
            client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_h"), session: session),
            store: ShaFileStore(folder: folder))
        let attempts = try await http.myAttempts(wallId: wall)
        #expect(attempts.map(\.ascent) == [.flash])
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/me/attempts")
        #expect(request.url?.query() == "wallId=\(WallPaths.id(wall))")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_h")
    }

    @MainActor
    @Test func aWaitingGoCanBeTakenBack() async {
        let queue = MarkQueue(writer: ScriptedMarkWriter([.retry]), file: nil)
        queue.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        let first = mark(.logAttempt(type: .attempt, requestId: UUID(), at: .now))
        let second = mark(.logAttempt(type: .send, requestId: UUID(), at: .now))
        queue.add(first)
        queue.add(second)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(queue.cancel(second.id))
        #expect(queue.entries.map(\.id) == [first.id])
        #expect(!queue.cancel(UUID()))
        queue.discard()
    }
}
