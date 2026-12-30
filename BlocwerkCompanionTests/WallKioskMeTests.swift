import Foundation
import os
import Testing
@testable import Blocwerk

/// The reader's own place on a wall's kiosk tablet. Anyone at the tablet can act as them, so what is said is what stands.
@MainActor
struct WallKioskMeTests {
    private let wide = WallFixtureIDs.wide

    private nonisolated static func body(_ appears: Bool, _ hasPin: Bool) -> Data {
        Data(#"{"appears":\#(appears),"hasPin":\#(hasPin)}"#.utf8)
    }

    /// Before a change the reader is not listed; it is answered by `change`, and a read after it says `after`.
    private func model(
        change: Int, refusal: String = "", after: (Bool, Bool) = (false, false), readAgain: Int = 200
    ) async -> (WallKioskMeModel, HTTPWallAdminService, URL) {
        let changed = OSAllocatedUnfairLock(initialState: false)
        let stands = Self.body(after.0, after.1)
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod != "GET" {
                changed.withLock { $0 = true }
                return (change, Data(refusal.utf8))
            }
            return changed.withLock { $0 } ? (readAgain, stands) : (200, Self.body(false, false))
        }
        let service = HTTPWallAdminService(client: APIClient(baseURL: base, session: session))
        let model = WallKioskMeModel(wallId: wide)
        await model.load(service)
        return (model, service, base)
    }

    private func sent(_ base: URL) throws -> URLRequest {
        try #require(StubURLProtocol.recorded(for: base).first { $0.httpMethod != "GET" })
    }

    private func text(_ request: URLRequest) -> String {
        String(decoding: request.httpBody ?? Data(), as: UTF8.self)
    }

    @Test func aPinIsSentAlone() async throws {
        let (model, service, base) = await model(change: 204)
        await model.appear(service, pin: "0420")
        let request = try sent(base)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/api/v1/walls/\(WallPaths.id(wide))/kiosk/me")
        #expect(text(request) == #"{"pin":"0420"}"#)
        #expect(model.said == .saved(KioskPresence(appears: true, hasPin: true)))
        #expect(model.presence == KioskPresence(appears: true, hasPin: true))
    }

    @Test func goingWithoutAPinIsSaid() async throws {
        let (model, service, base) = await model(change: 204)
        await model.appear(service, pin: nil)
        let request = try sent(base)
        #expect(text(request) == #"{"withoutPin":true}"#)
        #expect(model.said?.words == "You're on this wall's kiosk, without a PIN.")
    }

    @Test func removingOneself() async throws {
        let (model, service, base) = await model(change: 204)
        await model.remove(service)
        let request = try sent(base)
        #expect(request.httpMethod == "DELETE")
        #expect(model.presence?.appears == false)
        #expect(model.said?.words == "You no longer appear on this wall's kiosk.")
    }

    @Test func aRefusalShowsTheServersWords() async {
        let (model, service, _) = await model(change: 400, refusal: #"{"message":"A kiosk PIN must be 4 to 8 digits."}"#)
        await model.appear(service, pin: "1234")
        #expect(model.said == .refused("A kiosk PIN must be 4 to 8 digits."))
        #expect(model.presence?.appears == false)
    }

    /// The instance says that there is a PIN, not which.
    @Test(arguments: [StubURLProtocol.offline, 502])
    func afterALostAnswerANewPinIsNotCalledSaved(status: Int) async {
        let (model, service, _) = await model(change: status, after: (true, true))
        await model.appear(service, pin: "1234")
        #expect(model.said == .pinUnclear)
        #expect(model.said?.isSaved == false)
        #expect(model.presence == KioskPresence(appears: true, hasPin: true))
    }

    @Test func aLostAnswerThatSavedItIsCalledSaved() async {
        let (model, service, _) = await model(change: 502, after: (true, false))
        await model.appear(service, pin: nil)
        #expect(model.said == .saved(KioskPresence(appears: true, hasPin: false)))
    }

    @Test func aLostAnswerThatChangedNothingSaysSo() async {
        let (model, service, _) = await model(change: 502, after: (true, true))
        await model.remove(service)
        #expect(model.said == .unchanged("The instance could not do this (502)."))
        #expect(model.presence?.appears == true)
    }

    @Test func whenNothingCanBeReadItIsUnknown() async {
        let (model, service, _) = await model(change: StubURLProtocol.offline, readAgain: StubURLProtocol.offline)
        await model.remove(service)
        #expect(model.said == .unknown(nil))
    }

    @Test(arguments: ["", #"{"message":"Only members of this wall can use its kiosk."}"#])
    func anOlderServerAndSomebodyWhoIsNoMemberAreOfferedNothing(body: String) async {
        let (session, base) = StubURLProtocol.session { _ in (404, Data(body.utf8)) }
        let model = WallKioskMeModel(wallId: wide)
        await model.load(HTTPWallAdminService(client: APIClient(baseURL: base, session: session)))
        #expect(model.presence == nil)
        #expect(model.said == nil)
    }

    @Test(arguments: [("1234", true), ("12345678", true), ("123", false), ("123456789", false), ("12a4", false), ("١٢", false)])
    func aPinHasFourToEightDigits(text: String, isPin: Bool) {
        #expect(WallKioskMeModel.isPin(text) == isPin)
    }

    @Test(arguments: [
        (true, true, true, "", false), (true, false, false, "", false), (true, true, true, "1234", true),
        (true, true, false, "", true), (true, false, true, "", true), (false, false, false, "", true),
    ])
    func onlyAChangeIsSaved(appears: Bool, hasPin: Bool, usesPin: Bool, pin: String, isChange: Bool) {
        let presence = KioskPresence(appears: appears, hasPin: hasPin)
        #expect(WallKioskMeModel.isChange(presence, usesPin: usesPin, pin: pin) == isChange)
    }

    @Test func rightsThatGoAlongAreNamed() {
        #expect(WallKioskMeSheet.warning(for: .member) == nil)
        #expect(WallKioskMeSheet.warning(for: .admin)?.contains("admin rights") == true)
        #expect(WallKioskMeSheet.warning(for: .moderator)?.contains("moderator rights") == true)
        #expect(WallKioskMeSheet.warning(for: nil) != nil)
    }
}
