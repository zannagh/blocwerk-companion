import Foundation
import Testing
@testable import Blocwerk

struct WallUpdateModeTests {
    private func wall(on: Bool?, by admin: UUID?) -> WallDocument {
        var wall = WallDocument(v: 1, wallId: UUID(), name: "W", description: nil, angle: 0, generation: 0, photoSha: nil, panels: [])
        wall.underMaintenance = on
        wall.maintenanceByUserId = admin
        return wall
    }

    private func settings(on: Bool, byMe: Bool?, role: WallRole) -> WallSettings {
        WallSettings(
            name: "W", description: nil, angle: 0, underMaintenance: on, myRole: role, ownerId: UUID(), photoSha: nil,
            panelCount: 0, allowAnonymousKiosk: false, allowKioskKeyboardShortcuts: false, underMaintenanceByMe: byMe)
    }

    @Test func theDocumentHidesTheWallFromAllButItsAdmin() {
        let admin = UUID()
        #expect(!WallUpdateMode.hides(wall(on: true, by: admin), readerId: admin))
        #expect(WallUpdateMode.hides(wall(on: true, by: admin), readerId: UUID()))
        #expect(WallUpdateMode.hides(wall(on: true, by: admin), readerId: nil))
        #expect(!WallUpdateMode.hides(wall(on: false, by: nil), readerId: nil))
        // The document wins over the settings.
        #expect(!WallUpdateMode.hides(wall(on: false, by: nil), readerId: UUID(), settings: settings(on: true, byMe: false, role: .member)))
    }

    @Test func anOlderDocumentFallsBackToTheSettings() {
        let old = wall(on: nil, by: nil)
        #expect(WallUpdateMode.hides(old, readerId: UUID(), settings: settings(on: true, byMe: false, role: .admin)))
        #expect(!WallUpdateMode.hides(old, readerId: UUID(), settings: settings(on: true, byMe: true, role: .admin)))
        // A server before `underMaintenanceByMe`: admins see the wall.
        #expect(!WallUpdateMode.hides(old, readerId: UUID(), settings: settings(on: true, byMe: nil, role: .admin)))
        #expect(WallUpdateMode.hides(old, readerId: UUID(), settings: settings(on: true, byMe: nil, role: .member)))
        #expect(!WallUpdateMode.hides(old, readerId: UUID()))
    }

    @Test func theDocumentFieldsDecode() throws {
        let admin = UUID()
        let json = #"{"v":1,"wallId":"\#(UUID().uuidString)","name":"W","description":null,"angle":0,"generation":0,"photoSha":null,"panels":[],"underMaintenance":true,"maintenanceByUserId":"\#(admin.uuidString)"}"#
        let decoded = try JSONDecoder().decode(WallDocument.self, from: Data(json.utf8))
        #expect(decoded.underMaintenance == true && decoded.maintenanceByUserId == admin)
    }
}
