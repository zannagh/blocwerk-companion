import Foundation

/// The reader's own place on the tablet: `GET`, `PUT` and `DELETE /api/v1/walls/{w}/kiosk/me`.
extension HTTPWallAdminService {
    func kioskPresence(_ wallId: UUID) async throws -> KioskPresence {
        try await call("GET", wall(wallId, "kiosk/me"))
    }

    func appearOnKiosk(_ wallId: UUID, pin: String?) async throws {
        try await send("PUT", wall(wallId, "kiosk/me"), body: JSONEncoder().encode(KioskPresenceRequest(pin: pin)))
    }

    func leaveKiosk(_ wallId: UUID) async throws {
        try await send("DELETE", wall(wallId, "kiosk/me"))
    }
}
