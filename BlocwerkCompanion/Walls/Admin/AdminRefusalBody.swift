import Foundation

/// An admin refusal's body: `{ message }`, and on the scan routes `problems[]`.
struct AdminRefusalBody: Decodable, Sendable {
    var message: String?
    var problems: [String]?
}
