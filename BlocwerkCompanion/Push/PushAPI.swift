import Foundation

/// The instance's push token routes, device key only.
extension APIClient {
    /// Stores this iPhone's token for the key this client signs with; a new token replaces the old one.
    func registerPushToken(_ token: String, environment: PushEnvironment, instance: URL) async throws {
        let body = PushTokenRequest(token: token, environment: environment, instanceUrl: instance.absoluteString)
        try await send("api/v1/me/devices/apns", method: "PUT", body: JSONEncoder().encode(body))
    }

    /// Removes the token of the key this client signs with (sign-out, or notifications turned off here).
    func unregisterPushToken() async throws {
        try await send("api/v1/me/devices/apns", method: "DELETE")
    }
}
