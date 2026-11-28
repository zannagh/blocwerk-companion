import Foundation

/// One paint colour of the hold palette: its key, name, fill and outline.
struct HoldColor: Hashable, Sendable {
    let key: String
    let displayName: String
    let hex: UInt32
    let strokeHex: UInt32
}
