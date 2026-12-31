import Foundation

/// The body of `POST /api/v1/gyms`, as far as the app fills it.
struct NewGym: Encodable, Equatable, Sendable {
    let name: String
    /// Street and town; the town after the last comma is where a second gym of this name is looked for.
    let address: String
    let addAnyway: Bool
}
