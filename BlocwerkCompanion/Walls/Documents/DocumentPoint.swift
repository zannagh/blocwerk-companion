import Foundation

/// An offset from a hold's centre, in the panel image's normalised space (the server's `DocumentPoint`).
struct DocumentPoint: Codable, Hashable, Sendable {
    let dx: Double
    let dy: Double
}
