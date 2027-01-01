import Foundation

/// Why the video writer gave up. Its own words say little ("The operation could not be
/// completed"): the codes are what tells one cause from another.
struct VideoFailure: Equatable, Sendable {
    var message: String
    var domain: String?
    var code: Int?
    /// Domain and code of each error below it, outermost first.
    var underlying: String?

    init(message: String, domain: String? = nil, code: Int? = nil, underlying: String? = nil) {
        self.message = message
        self.domain = domain
        self.code = code
        self.underlying = underlying
    }

    init(_ error: (any Error)?) {
        guard let error = error as NSError? else {
            self.init(message: "")
            return
        }
        var below: [String] = []
        var next = error.userInfo[NSUnderlyingErrorKey] as? NSError
        while let current = next, below.count < 5 {
            below.append("\(current.domain) \(current.code)")
            next = current.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        self.init(
            message: error.localizedDescription, domain: error.domain, code: error.code,
            underlying: below.isEmpty ? nil : below.joined(separator: ", "))
    }
}
