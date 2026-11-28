import Foundation
import Testing
@testable import Blocwerk

struct RedirectTests {
    @Test(arguments: [
        ("https://blocwerk.app/a", "https://blocwerk.app/b", true),
        ("https://blocwerk.app/a", "https://evil.example/b", false),
        ("https://blocwerk.app/a", "http://blocwerk.app/b", false),
        ("https://blocwerk.app/a", "https://blocwerk.app:8443/b", false),
        ("http://localhost:5050/a", "http://localhost:5050/b", true),
    ])
    func followsOnlyTheSameOrigin(from: String, to: String, allowed: Bool) {
        #expect(SameOriginRedirects.allows(from: URL(string: from), to: URL(string: to)) == allowed)
    }

    @Test func theDelegateDropsACrossHostRedirect() async {
        let session = URLSession(configuration: .ephemeral)
        let original = URLRequest(url: URL(string: "https://blocwerk.app/api/v1/me/account")!)
        let task = session.dataTask(with: original)
        let response = HTTPURLResponse(
            url: original.url!, statusCode: 302, httpVersion: nil, headerFields: ["Location": "https://evil.example/"])!
        var next = URLRequest(url: URL(string: "https://evil.example/")!)
        next.setValue("Bearer bwk_secret", forHTTPHeaderField: "Authorization")
        let delegate = SameOriginRedirects()
        let followed = await decision(delegate, session, task, response, next)
        #expect(followed == nil)
        var same = next
        same.url = URL(string: "https://blocwerk.app/api/v1/me/account/")
        let kept = await decision(delegate, session, task, response, same)
        #expect(kept == same)
        task.cancel()
    }

    private func decision(
        _ delegate: SameOriginRedirects, _ session: URLSession, _ task: URLSessionTask,
        _ response: HTTPURLResponse, _ request: URLRequest
    ) async -> URLRequest? {
        await withCheckedContinuation { continuation in
            delegate.urlSession(
                session, task: task, willPerformHTTPRedirection: response, newRequest: request
            ) { continuation.resume(returning: $0) }
        }
    }
}
