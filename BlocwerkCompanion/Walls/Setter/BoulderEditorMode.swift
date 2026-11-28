import Foundation

/// What the setter form does: a new boulder (perhaps a variant of another), or a revise of one.
enum BoulderEditorMode: Hashable, Sendable {
    case create(variantOf: UUID?)
    case revise(UUID)
}
