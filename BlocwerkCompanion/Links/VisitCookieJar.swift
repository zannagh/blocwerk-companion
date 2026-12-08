import Foundation
import Synchronization

/// The cookies one visitor link's instance sets (the antiforgery cookie, then the visit cookie), kept in memory for
/// that instance only: taken from each answer's `Set-Cookie`, sent back on the next request, and handed to the guest's
/// web view. Nothing is kept on disk and no other site's cookie is ever stored or sent.
final class VisitCookieJar: Sendable {
    let origin: URL
    private let stored = Mutex<[HTTPCookie]>([])

    init(origin: URL) {
        self.origin = origin
    }

    var cookies: [HTTPCookie] {
        stored.withLock { $0 }
    }

    /// Keeps the cookies an answer from the instance sets; an answer from anywhere else is ignored.
    func take(_ response: HTTPURLResponse) {
        guard let url = response.url, Self.sameOrigin(url, origin) else {
            return
        }
        let fields = response.allHeaderFields.reduce(into: [String: String]()) { fields, field in
            if let name = field.key as? String, let value = field.value as? String {
                fields[name] = value
            }
        }
        let set = HTTPCookie.cookies(withResponseHeaderFields: fields, for: url)
        stored.withLock { cookies in
            cookies.removeAll { old in set.contains { $0.name == old.name && $0.path == old.path } }
            cookies.append(contentsOf: set)
        }
    }

    /// The request with the kept cookies, when it goes to the instance.
    func attach(to request: URLRequest) -> URLRequest {
        guard let url = request.url, Self.sameOrigin(url, origin) else {
            return request
        }
        var request = request
        for (name, value) in HTTPCookie.requestHeaderFields(with: cookies) {
            request.setValue(value, forHTTPHeaderField: name)
        }
        return request
    }

    static func sameOrigin(_ url: URL, _ origin: URL) -> Bool {
        url.scheme == origin.scheme && url.host()?.lowercased() == origin.host()?.lowercased() && url.port == origin.port
    }
}
