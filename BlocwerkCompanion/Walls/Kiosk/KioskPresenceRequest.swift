/// The body of `PUT /api/v1/walls/{w}/kiosk/me`: a PIN, or that there is to be none. Never both and never neither.
struct KioskPresenceRequest: Encodable, Equatable, Sendable {
    let pin: String?
    let withoutPin: Bool?

    init(pin: String?) {
        self.pin = pin
        withoutPin = pin == nil ? true : nil
    }
}
