import Foundation

/// A virtual hold was made real or two were joined: the hold that is left. There is no batch to undo it.
struct HoldVirtualResult: Decodable, Equatable, Sendable {
    let holdId: UUID
}
