import Foundation

/// The browser half of signing in: the consent page URL on the instance, and the callback the
/// instance redirects to (`blocwerk-companion://auth?code=…&state=…`).
struct DeviceLink: Sendable {
    static let callbackScheme = "blocwerk-companion"
    static let redirectURI = "blocwerk-companion://auth"

    let instance: URL
    let state: String
    let pkce: PKCE
    let device: String
    /// The person wants an account: the page opens the sign-up before the link (an older server ignores it).
    let signup: Bool

    init(instance: URL, device: String, signup: Bool = false, state: String = Base64URL.random(bytes: 32), pkce: PKCE = .generate()) {
        self.instance = instance
        self.device = device
        self.signup = signup
        self.state = state
        self.pkce = pkce
    }

    /// The code the consent page shows too; see `MatchCode`.
    var matchCode: String {
        MatchCode.code(for: pkce.challenge)
    }

    /// `/device-link?state&code_challenge&code_challenge_method=S256&device&redirect_uri`.
    var pageURL: URL {
        var parts = URLComponents(url: instance.appending(path: "device-link"), resolvingAgainstBaseURL: false)
        parts?.queryItems = [
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: pkce.challenge),
            URLQueryItem(name: "code_challenge_method", value: PKCE.method),
            URLQueryItem(name: "device", value: device),
            URLQueryItem(name: "redirect_uri", value: Self.redirectURI),
        ] + (signup ? [URLQueryItem(name: "signup", value: "1")] : [])
        // `+` is legal in a query but a server reads it as a space.
        let query = parts?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        parts?.percentEncodedQuery = query
        return parts?.url ?? instance
    }

    /// The one-time code from the callback, after checking it answers this request.
    func code(from callback: URL) throws(DeviceLinkError) -> String {
        guard let parts = URLComponents(url: callback, resolvingAgainstBaseURL: false),
              parts.scheme == Self.callbackScheme, parts.host == "auth"
        else {
            throw .malformedCallback
        }
        let items = parts.queryItems ?? []
        func value(_ name: String) -> String? {
            items.first { $0.name == name }?.value
        }
        guard value("state") == state else {
            throw .stateMismatch
        }
        if let error = value("error") {
            throw error == "access_denied" ? .cancelled : .refused(error)
        }
        guard let code = value("code"), !code.isEmpty else {
            throw .malformedCallback
        }
        return code
    }
}
