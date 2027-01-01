import Foundation
import Testing
@testable import Blocwerk

/// Who asks to join: what the person is told before sending, and what the wall's admins are sent.
@MainActor
struct WhoAsksTests {
    private let wall = UUID()
    private let account = #""account":{"name":"Alex Example","email":"alex@example.com"}"#

    private func model(serves: Bool, answering extra: String) async -> (AccessRequestModel, URL) {
        let (session, base) = StubURLProtocol.session { _ in (200, Data("{\"phase\":\"canRequest\"\(extra)}".utf8)) }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_abc"), session: session)
        let model = AccessRequestModel(wallId: wall, client: client)
        model.servesAccounts = serves
        await model.refresh()
        return (model, base)
    }

    private func sent(_ base: URL) throws -> [String: Any] {
        let request = try #require(StubURLProtocol.recorded(for: base).last { $0.httpMethod == "POST" })
        return try #require(try JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: Any])
    }

    @Test func aReaderWhoWasShownTheirAccountSaysSoAndSendsNoName() async throws {
        let (model, base) = await model(serves: true, answering: ",\(account)")
        #expect(model.shownAccount == RequesterAccount(name: "Alex Example", email: "alex@example.com"))
        model.shownName = "Al"
        model.note = "Hi"
        #expect(await model.send())
        let body = try sent(base)
        #expect(body["showsAccount"] as? Bool == true)
        #expect(body["note"] as? String == "Hi")
        #expect(body.count == 2)
    }

    @Test(arguments: [(false, true), (true, false)])
    func withoutTheNewServerOrTheValuesNothingIsClaimed(serves: Bool, hasAccount: Bool) async throws {
        let (model, base) = await model(serves: serves, answering: hasAccount ? ",\(account)" : "")
        #expect(model.shownAccount == nil)
        model.shownName = "Al"
        #expect(await model.send())
        let body = try sent(base)
        #expect(body["showsAccount"] == nil)
        #expect(body["shownName"] as? String == "Al")
    }

    @Test(arguments: [
        (#""email":"a@example.com","emailConfirmed":false"#, true),
        (#""email":"a@example.com","emailConfirmed":true"#, false),
        (#""email":"a@example.com""#, false),
        (#""email":null,"emailConfirmed":false"#, false),
    ])
    func theFormSaysNotConfirmedAsTheAdminsReadIt(fields: String, says: Bool) async {
        let (model, _) = await model(serves: true, answering: #","account":{"name":"Alex",\#(fields)}"#)
        #expect(model.shownAccount?.showsNotConfirmed == says)
    }

    @Test func theSentenceNamesTheAddressOnlyWhereThereIsOne() {
        #expect(RequesterAccountPreview.sentence(hasEmail: true)
            == "The wall's admins will see your name and e-mail address.")
        #expect(RequesterAccountPreview.sentence(hasEmail: false)
            == "The wall's admins will see your name, and your e-mail address if you add one.")
    }

    @Test(arguments: [
        (ContractVersion(major: 1, minor: 27), false), (ContractVersion(major: 1, minor: 28), true),
    ])
    func theNewFormStartsWithAppAPI128(version: ContractVersion, shows: Bool) {
        #expect(ServedContract(current: version, oldest: version).showsRequesterAccounts == shows)
    }

    @Test func adminsReadTheAddressWhereItIsSent() throws {
        let json = """
            [{"id":"00000000-0000-0000-0000-0000000000a1","name":"Alex","nameIsTheirOwnChoice":false,"accountAgeDays":3,
            "note":null,"createdAt":"2027-01-01T10:00:00+00:00","email":"alex@example.com","emailConfirmed":false},
            {"id":"00000000-0000-0000-0000-0000000000a2","name":"Older","nameIsTheirOwnChoice":true,"accountAgeDays":3,
            "note":null,"createdAt":"2027-01-01T10:00:00+00:00","email":null,"emailConfirmed":false}]
            """
        let requests = try DocumentDecoder.decode([JoinRequest].self, from: Data(json.utf8))
        #expect(requests.map(\.email) == ["alex@example.com", nil])
        #expect(requests.first?.emailConfirmed == false)
    }

    @Test func theAttentionListCarriesTheAddressToo() throws {
        let json = """
            {"kind":"AccessRequest","group":"PeopleAsking","id":"00000000-0000-0000-0000-0000000000a1","title":"Alex",
            "time":"2027-01-01T10:00:00+00:00","email":"alex@example.com","emailConfirmed":true}
            """
        let entry = try DocumentDecoder.decode(AttentionEntry.self, from: Data(json.utf8))
        #expect(entry.email == "alex@example.com")
        #expect(entry.emailConfirmed == true)
    }
}
