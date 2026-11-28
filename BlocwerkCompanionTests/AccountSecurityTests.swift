import Foundation
import Testing

@testable import Blocwerk

@MainActor
struct AccountSecurityTests {
    private struct Service: ProfileService {
        var answer: Result<AccountSecurity, any Error>
        var cacheIdentity: String { "test" }
        func profile() async throws -> MeProfile { throw APIError.status(404) }
        func update(_ patch: ProfilePatch) async throws -> MeProfile { throw APIError.status(404) }
        func walls() async throws -> [MeWall] { [] }
        func member(_ id: UUID, windowDays: Int, groupBy: String) async throws -> UserProfile? { nil }
        func unlinkApple() async throws {}
        func security() async throws -> AccountSecurity { try answer.get() }
    }

    private let sample = AccountSecurity(
        email: "a@b.c", emailVerified: false, hasPassword: true, loginUsername: nil, totpEnabled: true,
        linkedProviders: ["Apple"], manageUrl: "/profile?tab=account")

    @Test func decodesTheServerShape() throws {
        let json = """
            {"email":"a@b.c","emailVerified":true,"hasPassword":false,"loginUsername":"alex","totpEnabled":false,
             "linkedProviders":["Google","Apple"],"manageUrl":"/profile?tab=account"}
            """
        let security = try DocumentDecoder.decode(AccountSecurity.self, from: Data(json.utf8))
        #expect(security.email == "a@b.c")
        #expect(security.hasPassword == false)
        #expect(security.loginUsername == "alex")
        #expect(security.linkedProviders == ["Google", "Apple"])
        #expect(security.manageUrl == "/profile?tab=account")
    }

    @Test func loadsTheState() async {
        let model = AccountSecurityModel(service: Service(answer: .success(sample)))
        await model.load()
        #expect(model.phase == .loaded(sample))
    }

    @Test func aMissingRouteFallsBackToTheWebLink() async {
        let model = AccountSecurityModel(service: Service(answer: .failure(APIError.status(404))))
        await model.load()
        #expect(model.phase == .unavailable)
    }

    @Test func otherFailuresShowASentence() async {
        let model = AccountSecurityModel(service: Service(answer: .failure(APIError.status(500))))
        await model.load()
        guard case .failed(let message) = model.phase else {
            Issue.record("expected failed")
            return
        }
        #expect(!message.isEmpty)
    }

    @Test func emailTextMarksAnUnverifiedAddress() {
        #expect(AccountSecurityCard.emailText(sample) == "a@b.c (not verified)")
        var none = sample
        none.email = nil
        #expect(AccountSecurityCard.emailText(none) == "None")
    }

    @Test func providersGetTheirDisplayNames() {
        #expect(["github", "google", "microsoft", "apple", "other"].map(AccountSecurityCard.providerName)
            == ["GitHub", "Google", "Microsoft", "Apple", "Other"])
    }
}
