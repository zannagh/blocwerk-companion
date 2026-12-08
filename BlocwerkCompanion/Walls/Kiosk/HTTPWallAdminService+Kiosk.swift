import Foundation

/// "Register a tablet": `POST /api/v1/walls/{w}/kiosk/pairings` with the code the tablet shows.
extension HTTPWallAdminService {
    func approveKioskPairing(_ wallId: UUID, code: String) async throws {
        try await send("POST", wall(wallId, "kiosk/pairings"), body: JSONEncoder().encode(KioskPairingRequest(code: code)))
    }
}
