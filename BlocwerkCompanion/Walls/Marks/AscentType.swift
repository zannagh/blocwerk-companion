import Foundation

/// What a logged go was, as the server names it.
enum AscentType: String, Codable, CaseIterable, Sendable {
    case attempt = "Attempt"
    case send = "Send"
    case flash = "Flash"
}
