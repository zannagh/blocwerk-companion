import Foundation

/// The reader's own place on the tablet, in memory; at first they are not on it.
extension StubWallAdminService {
    func kioskPresence(_ wallId: UUID) async throws -> KioskPresence {
        kioskPresences[wallId] ?? KioskPresence(appears: false, hasPin: false)
    }

    func appearOnKiosk(_ wallId: UUID, pin: String?) async throws {
        kioskPresences[wallId] = KioskPresence(appears: true, hasPin: pin != nil)
    }

    func leaveKiosk(_ wallId: UUID) async throws {
        kioskPresences[wallId] = nil
    }
}
