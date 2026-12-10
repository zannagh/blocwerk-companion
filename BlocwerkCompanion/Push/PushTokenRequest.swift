import Foundation

/// The body of `PUT /api/v1/me/devices/apns`: the token in hex, its gateway, and the instance address, which the server
/// echoes in every notification so a tap opens the right instance.
struct PushTokenRequest: Encodable, Equatable {
    let token: String
    let environment: PushEnvironment
    let instanceUrl: String
}
