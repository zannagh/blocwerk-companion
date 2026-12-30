/// Whether a wall's kiosk tablet lists the reader, and whether picking them there takes a PIN
/// (`GET /api/v1/walls/{w}/kiosk/me`, contract 1.11.0).
struct KioskPresence: Codable, Equatable, Sendable {
    let appears: Bool
    let hasPin: Bool
}
