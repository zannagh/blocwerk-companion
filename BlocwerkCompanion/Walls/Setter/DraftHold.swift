import Foundation

/// One hold of a draft and its role, as the server's `BoulderHoldDto` names them.
struct DraftHold: Codable, Hashable, Sendable {
    let holdId: UUID
    let type: HoldKind
    let usage: HoldUsage
}
