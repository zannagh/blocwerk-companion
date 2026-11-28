import Foundation
@testable import Blocwerk

/// Stands in for the browser sheet: answers with a callback built from the page URL it was given.
@MainActor
final class FakeWebAuthenticator: WebAuthenticator {
    var answer: (URL) -> Result<URL, DeviceLinkError>
    private(set) var opened: [URL] = []

    init(answer: @escaping (URL) -> Result<URL, DeviceLinkError>) {
        self.answer = answer
    }

    func authenticate(_ url: URL, callbackScheme: String) async throws(DeviceLinkError) -> URL {
        opened.append(url)
        return try answer(url).get()
    }

    /// Approves the link: echoes the page's state with `code`.
    static func approving(code: String) -> FakeWebAuthenticator {
        FakeWebAuthenticator { page in
            let state = URLComponents(url: page, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "state" }?.value ?? ""
            return .success(URL(string: "blocwerk-companion://auth?code=\(code)&state=\(state)")!)
        }
    }
}
