import Foundation

/// An instance's `426` with `client-update-required`, seen by any transport: the app then asks the active instance
/// again and shows its update screen.
enum UpdateRequiredSignal {
    static let status = 426
    static let code = "client-update-required"

    private struct Refusal: Decodable {
        let code: String?
    }

    static func isUpdateRequired(status: Int, body: Data?) -> Bool {
        status == Self.status && body.flatMap { try? JSONDecoder().decode(Refusal.self, from: $0) }?.code == code
    }

    static func observe(status: Int, body: Data?) {
        if isUpdateRequired(status: status, body: body) {
            NotificationCenter.default.post(name: .clientUpdateRequired, object: nil)
        }
    }
}

extension Notification.Name {
    static let clientUpdateRequired = Notification.Name("clientUpdateRequired")
}
