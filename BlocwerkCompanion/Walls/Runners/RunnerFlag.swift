import Foundation

/// The body of the runner switches: `{ "value": true|false }`.
struct RunnerFlag: Encodable, Equatable, Sendable {
    let value: Bool
}
