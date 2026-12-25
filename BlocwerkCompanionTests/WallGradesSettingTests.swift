import Foundation
import Testing
@testable import Blocwerk

/// "Allow grades in between": read with the wall's settings, changed through a route of its own, by moderators too.
@MainActor
struct WallGradesSettingTests {
    private let wall = WallFixtureIDs.wide

    private func service(_ field: String, role: String = "Moderator", putStatus: Int = 200) -> (HTTPWallAdminService, URL) {
        let json = #"{"name":"W","angle":20,"underMaintenance":false,"myRole":"\#(role)","ownerId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","#
            + #""panelCount":1,"allowAnonymousKiosk":false,"allowKioskKeyboardShortcuts":false"# + field + "}"
        let (session, base) = StubURLProtocol.session { request in
            (request.httpMethod == "PUT" ? putStatus : 200, Data(json.utf8))
        }
        return (HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)), base)
    }

    /// An older server does not say it.
    @Test(arguments: [("", nil), (#","inBetweenGrades":true"#, true), (#","inBetweenGrades":false"#, false)] as [(String, Bool?)])
    func itIsReadWithTheSettings(field: String, expected: Bool?) async throws {
        let (service, _) = service(field)
        #expect(try await service.settings(wall).inBetweenGrades == expected)
    }

    @Test func itIsSentToItsOwnRoute() async throws {
        let (service, base) = service(#","inBetweenGrades":true"#)
        #expect(try await service.setInBetweenGrades(wall, allowed: true).inBetweenGrades == true)
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.httpMethod == "PUT")
        #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/in-between-grades")
        #expect(String(decoding: try #require(sent.httpBody), as: UTF8.self) == #"{"allowed":true}"#)
    }

    @Test(arguments: [("Admin", true), ("Moderator", true), ("Member", false), ("Guest", false)])
    func adminsAndModeratorsMayChangeIt(role: String, may: Bool) async {
        let (service, _) = service(#","inBetweenGrades":false"#, role: role)
        let model = WallAdminModel(wallId: wall)
        #expect(!model.mayChangeGrades)
        await model.loadSettings(service)
        #expect(model.mayChangeGrades == may)
    }

    @Test func aFailedChangeLeavesTheSwitchAsItWas() async {
        let (service, _) = service(#","inBetweenGrades":false"#, putStatus: 500)
        let model = WallAdminModel(wallId: wall)
        await model.loadSettings(service)
        #expect(await !model.setInBetweenGrades(service, allowed: true))
        #expect(model.settings?.inBetweenGrades == false && model.failure != nil)
    }
}
