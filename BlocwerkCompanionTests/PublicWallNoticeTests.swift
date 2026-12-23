import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct PublicWallNoticeTests {
    nonisolated private static let asOf = "2026-03-05T10:11:12.1234567+00:00"

    nonisolated private static func body(sharesInfo: Bool = false, leftOut: Bool = false, since: String = "null") -> Data {
        Data("""
        {"walls":["Attic"],"sharesInfo":\(sharesInfo),"leftOut":\(leftOut),"commentsSince":\(since),"asOf":"\(asOf)"}
        """.utf8)
    }

    private func service(
        _ handler: @escaping @Sendable (URLRequest) -> (Int, Data)
    ) -> (APIPublicWallNoticeService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (APIPublicWallNoticeService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func posts(_ base: URL) -> [URLRequest] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "POST" }
    }

    private func notice(sharesInfo: Bool = false, leftOut: Bool = false, since: String = "null") throws -> PublicWallNotice {
        try DocumentDecoder.decode(
            PublicWallNotice.self, from: Self.body(sharesInfo: sharesInfo, leftOut: leftOut, since: since))
    }

    @Test func saysWhatVisitorsSee() throws {
        #expect(try notice(sharesInfo: true).text.hasPrefix("Visitors see your name, your comments"))
        #expect(try notice(leftOut: true).text.hasPrefix("Your answer for public walls is \"Nothing\""))
        #expect(try notice().text.hasPrefix("Visitors can read the comments you write there from now on, and see"))
        let since = try notice(since: #""2026-03-05T23:30:00+00:00""#).text
        #expect(since.hasPrefix("Visitors can read the comments you wrote there since 5 March 2026, and see"))
    }

    @Test func namesTheWalls() {
        func title(_ walls: [String]) -> String {
            PublicWallNotice(walls: walls, sharesInfo: false, leftOut: false, commentsSince: nil, asOf: "").title
        }
        #expect(title(["Attic"]) == "Attic is open to visitors")
        #expect(title(["Attic", "Barn"]) == "Attic & Barn are open to visitors")
        #expect(title(["Attic", "Barn", "Cellar"]) == "Attic, Barn & Cellar are open to visitors")
    }

    @Test func nothingToTellAndAnOlderInstanceShowNothing() async throws {
        for status in [204, 404] {
            let (service, _) = service { _ in (status, Data()) }
            #expect(try await service.notice() == nil)
        }
    }

    @Test func gotItSendsTheMomentAsItCame() async throws {
        let (service, base) = service { request in request.httpMethod == "POST" ? (204, Data()) : (200, Self.body()) }
        let model = PublicWallNoticeModel()
        await model.load(from: service, owner: "a")
        #expect(model.notice(for: "a") != nil)
        #expect(posts(base).isEmpty)
        await model.close(for: "a")
        let sent = try #require(posts(base).first)
        #expect(sent.url?.path() == "/api/v1/me/public-wall-notice/seen")
        #expect(String(decoding: sent.httpBody ?? Data(), as: UTF8.self) == #"{"asOf":"\#(Self.asOf)"}"#)
        #expect(posts(base).count == 1)
        #expect(model.notice(for: "a") == nil)
    }

    @Test func aFailureKeepsTheNotice() async {
        let (service, _) = service { request in request.httpMethod == "POST" ? (500, Data()) : (200, Self.body()) }
        let model = PublicWallNoticeModel()
        await model.load(from: service, owner: "a")
        await model.close(for: "a")
        #expect(model.notice(for: "a") != nil)
        #expect(model.hasFailed)
        #expect(!model.isClosing)
    }

    @Test func aReadFromBeforeGotItDoesNotBringTheNoticeBack() async throws {
        let shown = try notice()
        let service = SlowNoticeService(notice: shown)
        let model = PublicWallNoticeModel()
        await model.load(from: service, owner: "a")
        await service.holdReads()
        let late = Task { await model.load(from: service, owner: "a") }
        await service.waitForHeldRead()
        await model.close(for: "a")
        await service.release()
        await late.value
        #expect(model.notice(for: "a") == nil)
    }

    @Test func anotherAccountNeitherSeesNorAnswersIt() async {
        let (first, firstBase) = service { _ in (200, Self.body()) }
        let (second, secondBase) = service { _ in (204, Data()) }
        let model = PublicWallNoticeModel()
        await model.load(from: first, owner: "a")
        #expect(model.notice(for: "b") == nil)
        #expect(model.notice(for: nil) == nil)
        await model.close(for: "b")
        await model.load(from: second, owner: "b")
        await model.close(for: "b")
        #expect(model.notice(for: "b") == nil)
        #expect(posts(firstBase).isEmpty)
        #expect(posts(secondBase).isEmpty)
    }
}
