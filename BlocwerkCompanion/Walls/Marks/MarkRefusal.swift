import Foundation

/// A refused write's body: `{ message, permanent }` on the marks routes, `{ message }` on the attempt route.
struct MarkRefusal: Decodable, Sendable {
    let message: String?
    let permanent: Bool?
    /// A stable reason when there is one (`terms-not-accepted`).
    let code: String?
}
