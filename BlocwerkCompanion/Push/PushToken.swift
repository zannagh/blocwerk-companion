import Foundation

/// The device token as the server stores it: lowercase hex.
enum PushToken {
    static func hex(_ token: Data) -> String {
        token.map { String(format: "%02x", $0) }.joined()
    }
}
