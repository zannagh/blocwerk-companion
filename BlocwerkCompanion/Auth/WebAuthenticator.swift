import Foundation

/// Opens the consent page in a browser sheet and returns the callback URL.
@MainActor
protocol WebAuthenticator {
    func authenticate(_ url: URL, callbackScheme: String) async throws(DeviceLinkError) -> URL
}
