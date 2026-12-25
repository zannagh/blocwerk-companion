import Foundation
import Testing
@testable import Blocwerk

/// "Never use this server's own runner for this wall": read with the wall's settings, changed alone.
@MainActor
struct ServersOwnRunnerTests {
    private let wall = WallFixtureIDs.wide

    private func service(_ field: String, patchStatus: Int = 200) -> (HTTPWallAdminService, URL) {
        let json = #"{"name":"W","angle":20,"underMaintenance":false,"myRole":"Admin","ownerId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","#
            + #""panelCount":1,"allowAnonymousKiosk":false,"allowKioskKeyboardShortcuts":false"# + field + "}"
        let (session, base) = StubURLProtocol.session { request in
            (request.httpMethod == "PATCH" ? patchStatus : 200, Data(json.utf8))
        }
        return (HTTPWallAdminService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_a"), session: session)), base)
    }

    /// An older server has no such setting: nil, and the switch stays away.
    @Test(arguments: [("", nil), (#","deploymentRunnerOptOut":null"#, nil), (#","deploymentRunnerOptOut":true"#, true)] as [(String, Bool?)])
    func itIsReadWithTheSettings(field: String, expected: Bool?) async throws {
        let (service, _) = service(field)
        #expect(try await service.settings(wall).deploymentRunnerOptOut == expected)
    }

    @Test func onlyThisSettingIsSent() async throws {
        let (service, base) = service(#","deploymentRunnerOptOut":true"#)
        #expect(try await service.change(wall, WallSettingsChange(deploymentRunnerOptOut: true)).deploymentRunnerOptOut == true)
        let sent = try #require(StubURLProtocol.recorded(for: base).first?.httpBody)
        #expect(String(decoding: sent, as: UTF8.self) == #"{"deploymentRunnerOptOut":true}"#)
    }

    @Test func aFailedChangeLeavesTheSwitchAsItWas() async {
        let (service, _) = service(#","deploymentRunnerOptOut":false"#, patchStatus: 500)
        let model = WallAdminModel(wallId: wall)
        await model.loadSettings(service)
        await model.change(service, WallSettingsChange(deploymentRunnerOptOut: true))
        #expect(model.settings?.deploymentRunnerOptOut == false && model.failure != nil)
    }
}
