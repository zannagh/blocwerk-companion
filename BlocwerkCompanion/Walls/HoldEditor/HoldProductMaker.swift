import Foundation

/// The manufacturer chosen in the picker: a known one, or with no id a name that is new.
struct HoldProductMaker: Equatable, Sendable {
    let id: UUID?
    let name: String
}
