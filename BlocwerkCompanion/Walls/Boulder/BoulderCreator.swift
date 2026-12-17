import Foundation

/// Who made a boulder, once its `boulder-meta` was read: `id` is nil when the instance names nobody.
struct BoulderCreator: Hashable, Sendable {
    let id: UUID?
}
