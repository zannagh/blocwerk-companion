import Foundation
import Testing
@testable import Blocwerk

/// The limit of walls of one's own, against a stub instance.
@MainActor
struct WallLimitTests {
    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(headers: [:], handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)
        return (HTTPWallAdminService(client: client), base)
    }

    private nonisolated static func allowance(mayAdd: Bool, request: String = "null") -> Data {
        Data(#"{"homeWalls":2,"allowed":2,"mayAdd":\#(mayAdd),"request":\#(request)}"#.utf8)
    }

    private nonisolated static func request(_ status: String, answer: String = "null") -> String {
        #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","reason":"r","status":"\#(status)","createdAt":"x","answer":\#(answer)}"#
    }

    @Test func atTheLimitItSaysSo() async {
        let (admin, _) = service { _ in (200, Self.allowance(mayAdd: false)) }
        let model = WallLimitModel()
        await model.load(admin)
        #expect(model.allowance?.mayAdd == false)
        #expect(model.allowance?.limitWords == "You have 2 walls of your own and your account allows 2. Walls in a gym do not count.")
    }

    @Test func anOlderInstanceShowsNothing() async {
        let (admin, _) = service { _ in (404, Data()) }
        let model = WallLimitModel()
        await model.load(admin)
        #expect(model.allowance == nil && model.error == nil)
    }

    @Test func askingSendsTheReasonAndReadsTheState() async {
        let (admin, base) = service { request in
            request.httpMethod == "POST"
                ? (201, Data())
                : (200, Self.allowance(mayAdd: false, request: Self.request("Pending")))
        }
        let model = WallLimitModel()
        model.reason = "  A second garage.  "
        await model.ask(admin)
        let sent = StubURLProtocol.recorded(for: base)
        #expect(sent.first?.url?.path() == "/api/v1/walls/requests")
        #expect(sent.first?.httpBody == Data(#"{"reason":"A second garage."}"#.utf8))
        #expect(model.allowance?.request?.isPending == true && model.reason.isEmpty && model.error == nil)
    }

    @Test func aRefusalIsShownInItsWords() async {
        let (admin, _) = service { request in
            request.httpMethod == "POST"
                ? (400, Data(#"{"message":"You asked three times today."}"#.utf8))
                : (200, Self.allowance(mayAdd: false, request: Self.request("Declined", answer: #""Not yet.""#)))
        }
        let model = WallLimitModel()
        model.reason = "Again"
        await model.ask(admin)
        #expect(model.error == "You asked three times today." && model.reason == "Again")
        #expect(model.allowance?.request?.declinedWords == "Your last request was declined: Not yet.")
    }

    @Test func theReasonStopsAt300() {
        let model = WallLimitModel()
        model.reason = String(repeating: "a", count: 400)
        #expect(model.reason.count == 300)
    }

    @Test func aSentRequestShowsAlthoughTheReadAfterItFails() async {
        let (admin, _) = service { request in request.httpMethod == "POST" ? (201, Data()) : (500, Data()) }
        let model = WallLimitModel()
        model.reason = "One more"
        await model.ask(admin)
        #expect(model.isWaiting && model.error == nil && model.reason.isEmpty)
    }

    @Test(arguments: [
        (StubURLProtocol.offline, "The instance could not be reached. Try again when you are online."),
        (404, "This instance does not let the app change walls yet."),
        (502, "The instance could not do this (502)."),
    ])
    func aRequestThatFailedSaysSo(status: Int, words: String) async {
        let (admin, _) = service { _ in (status, Data()) }
        let model = WallLimitModel()
        model.reason = "One more"
        await model.ask(admin)
        #expect(model.error == words && !model.isWaiting && model.reason == "One more")
    }

    @Test func aRefusedCreateMadeNothing() async {
        let (admin, _) = service { _ in (409, Data(#"{"message":"At the limit."}"#.utf8)) }
        let model = WallCreateModel(memory: .isolated())
        model.form = WallCreateForm(name: "Garage", angle: 30)
        await model.submit(admin)
        #expect(model.failure == "At the limit." && !model.mayHaveCreated)
    }

    @Test func gymsAreAddedFromContract123() {
        let served = { (minor: Int) in
            ServedContract(current: ContractVersion(major: 1, minor: minor), oldest: ContractVersion(major: 1, minor: 0))
        }
        #expect(!served(22).letsAccountsAddGyms && served(23).letsAccountsAddGyms)
    }
}
