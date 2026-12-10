import Foundation

/// A shared hold product of the `holds` document: a manufacturer's model. An unapproved one comes by its name only
/// (no buy link, no picture).
struct HoldsDocumentProduct: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let manufacturer: String
    let name: String
    let buyUrl: String?
    /// Changes when the picture does; nil without one.
    let imageSha: String?
}
