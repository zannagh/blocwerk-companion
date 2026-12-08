import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct KioskPairingTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPWallAdminService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPWallAdminService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func aKioskCodeIsSentAndARefusalKeepsItsWords() async throws {
        let (service, base) = service { request in
            let code = (try? JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as? [String: String])?["code"]
            return code == "123456" ? (204, Data())
                : (404, Data(#"{"message":"That code didn't work. Check the digits on the tablet, or ask it for a fresh code."}"#.utf8))
        }
        try await service.approveKioskPairing(wall, code: "123456")
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/kiosk/pairings")
        await #expect(throws: WallAdminError.refused("That code didn't work. Check the digits on the tablet, or ask it for a fresh code.")) {
            try await service.approveKioskPairing(wall, code: "999999")
        }
    }

    @Test func theQuestionNamesTheWall() {
        #expect(KioskPairingSection.question("The Attic") == "Pair a tablet for The Attic?")
    }
}
