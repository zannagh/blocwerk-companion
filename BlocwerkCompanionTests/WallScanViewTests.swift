import Foundation
import os
import Testing
@testable import Blocwerk

/// The scan view on kiosks: on a tablet it can show people, so what is said of the switch is what is stored.
@MainActor
struct WallScanViewTests {
    private let wide = WallFixtureIDs.wide

    private nonisolated static func settings(shown: Bool) -> String {
        """
        {"name":"W","angle":20,"underMaintenance":false,"myRole":"Admin","ownerId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10",
        "panelCount":1,"allowAnonymousKiosk":false,"allowKioskKeyboardShortcuts":false,"showScanViewOnKiosk":\(shown)}
        """
    }

    /// A change is answered by `change`; a read says `stored`, and after a change it is answered by `readAgain`.
    private func model(change: Int, stored: Bool, readAgain: Int = 200) async -> (WallAdminModel, HTTPWallAdminService, URL) {
        let changed = OSAllocatedUnfairLock(initialState: false)
        let (session, base) = StubURLProtocol.session { request in
            let text = Data(Self.settings(shown: stored).utf8)
            if request.httpMethod == "PATCH" {
                changed.withLock { $0 = true }
                return (change, text)
            }
            return (changed.withLock { $0 } ? readAgain : 200, text)
        }
        let service = HTTPWallAdminService(client: APIClient(baseURL: base, session: session))
        let model = WallAdminModel(wallId: wide, scanFirstMemory: .isolated())
        await model.loadSettings(service)
        return (model, service, base)
    }

    @Test func onlyTheSwitchIsSent() async {
        let (model, service, base) = await model(change: 200, stored: true)
        #expect(await model.setScanViewOnKiosk(service, true) == .saved(true))
        let sent = StubURLProtocol.recorded(for: base).first { $0.httpMethod == "PATCH" }?.httpBody
        #expect(sent.map { String(decoding: $0, as: UTF8.self) } == #"{"showScanViewOnKiosk":true}"#)
    }

    @Test func switchingOffIsSaved() async {
        let (model, service, _) = await model(change: 200, stored: false)
        #expect(await model.setScanViewOnKiosk(service, false) == .saved(false))
    }

    @Test(arguments: [401, 403, 429])
    func aRefusalSaysWhyAndThatNothingWasSaved(status: Int) async {
        let (model, service, _) = await model(change: status, stored: false)
        let said = await model.setScanViewOnKiosk(service, true)
        guard case .notSaved(let reason?) = said else {
            Issue.record("\(said)")
            return
        }
        #expect(!reason.isEmpty && !said.words.contains("No answer came"))
        #expect(model.failure == nil && model.settings?.showScanViewOnKiosk == false)
    }

    @Test func aBrokenInstanceWhoseSettingsCannotBeReadLeavesItUnknown() async {
        let (model, service, _) = await model(change: 502, stored: false, readAgain: 502)
        let said = await model.setScanViewOnKiosk(service, true)
        #expect(said == .unknown("The instance could not do this (502)."))
        #expect(!said.words.contains("No answer came"))
    }

    @Test func aLostAnswerThatSavedItIsCalledSaved() async {
        let (model, service, _) = await model(change: 502, stored: true)
        #expect(await model.setScanViewOnKiosk(service, true) == .saved(true))
    }

    @Test func anOlderServerHasNoSwitch() throws {
        let text = Self.settings(shown: true).replacingOccurrences(of: #","showScanViewOnKiosk":true"#, with: "")
        #expect(try DocumentDecoder.decode(WallSettings.self, from: Data(text.utf8)).showScanViewOnKiosk == nil)
    }
}
