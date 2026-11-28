import Foundation

/// The data document kinds the app reads.
enum DataDocumentKind: String, CaseIterable, Sendable {
    case wall
    case holds
    case boulders
    case comments
    case gallery
}
