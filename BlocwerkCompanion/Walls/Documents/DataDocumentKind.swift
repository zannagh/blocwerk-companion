import Foundation

/// The data document kinds the app reads (the server also has `gallery`).
enum DataDocumentKind: String, CaseIterable, Sendable {
    case wall
    case holds
    case boulders
    case comments
}
