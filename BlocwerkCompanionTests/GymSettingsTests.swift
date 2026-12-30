import Foundation
import Testing
@testable import Blocwerk

/// A gym's name, address and team: nothing this app does not show is lost by a save, and refusals use the web's words.
@MainActor
struct GymSettingsTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let other = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d002")!

    private nonisolated static func details(role: String?) -> String {
        """
        {"id":"\(gym)","name":"Boulder Gym","kind":"Gym","address":"Munich","latitude":48.1,"longitude":11.5,
        "externalGymId":"6b1b0c2e-1111-4a6f-9c11-00000000f001","isHidden":false,"isOwner":false,
        "myRole":\(role.map { "\"\($0)\"" } ?? "null")}
        """
    }

    private nonisolated static let team =
        "[{\"userId\":\"\(other)\",\"name\":\"Kim\",\"role\":\"Moderator\",\"isOwner\":false}]"

    private func opened(role: String? = "Admin", change: Int = 204, message: String = "") async -> (GymSettingsModel, URL) {
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod != "GET" {
                return (change, Data(message.utf8))
            }
            let text = request.url!.path().hasSuffix("/members") ? Self.team : Self.details(role: role)
            return (200, Data(text.utf8))
        }
        let model = GymSettingsModel(gymId: Self.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        await model.load()
        return (model, base)
    }

    private func body(_ method: String, from base: URL) -> [String: Any]? {
        StubURLProtocol.recorded(for: base).first { $0.httpMethod == method }?.httpBody
            .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }

    @Test func aSaveSendsTheRestBackAsItWas() async {
        let (model, base) = await opened()
        model.name = "New name"
        await model.save()
        let sent = body("PUT", from: base)
        #expect(sent?["name"] as? String == "New name" && sent?["address"] as? String == "Munich")
        #expect(sent?["latitude"] as? Double == 48.1 && sent?["longitude"] as? Double == 11.5)
        #expect((sent?["externalGymId"] as? String)?.lowercased() == "6b1b0c2e-1111-4a6f-9c11-00000000f001")
        #expect(sent?["kind"] as? String == "Gym")
        #expect(model.said == "Saved.")
    }

    @Test func aClimberSeesNoSettings() async {
        let (model, base) = await opened(role: nil)
        #expect(model.isMissing && model.gym == nil)
        #expect(!StubURLProtocol.recorded(for: base).contains { $0.url!.path().hasSuffix("/members") })
    }

    @Test func aRoleIsChangedAndTheSameOneSendsNothing() async {
        let (model, base) = await opened()
        await model.setRole(.moderator, of: model.members[0])
        #expect(body("PUT", from: base) == nil)
        await model.setRole(.admin, of: model.members[0])
        #expect(body("PUT", from: base)?["role"] as? String == "Admin")
        #expect(model.said == "Role changed.")
    }

    @Test func givingUpOnesOwnRoleLeavesThePage() async {
        let (model, base) = await opened(role: "Moderator")
        await model.remove(model.members[0], isReader: true)
        #expect(model.hasLeft)
        #expect(StubURLProtocol.recorded(for: base).last?.httpMethod == "DELETE")
    }

    @Test(arguments: [
        (404, "Member not found", GymSettingsModel.gone),
        (404, "Gym not found", GymSettingsModel.gone),
        (403, "Only the gym's admins can do this.", GymSettingsModel.adminsOnly),
        (400, "The gym's maintainer stays an admin. Hand the gym over first.",
         "The gym's maintainer stays an admin. Hand the gym over first."),
    ])
    func aRefusalUsesTheWebsWords(status: Int, message: String, shown: String) async {
        let (model, _) = await opened(change: status, message: "{\"message\":\"\(message)\"}")
        await model.remove(model.members[0], isReader: false)
        #expect(model.error == shown && !model.hasLeft && model.said == nil)
    }

    @Test func aLostAnswerShowsWhatStands() async {
        let (model, _) = await opened(change: 502)
        await model.setRole(.admin, of: model.members[0])
        #expect(model.error == GymSettingsModel.readAgain && model.said == nil)
    }
}
