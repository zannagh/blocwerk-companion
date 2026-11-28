import Foundation

/// A field of a merge patch: left out, set to null (clears it) or set to a value.
enum PatchField<Value: Encodable & Sendable>: Sendable {
    case absent
    case clear
    case set(Value)
}
