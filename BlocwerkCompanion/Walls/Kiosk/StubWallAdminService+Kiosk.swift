import Foundation

/// The tablet approval without a server: code `000000` is refused as the instance refuses an unknown one.
extension StubWallAdminService {
    func approveKioskPairing(_ wallId: UUID, code: String) async throws {
        if code.trimmingCharacters(in: .whitespaces) == "000000" {
            throw WallAdminError.refused("That code didn't work. Check the digits on the tablet, or ask it for a fresh code.")
        }
    }
}
