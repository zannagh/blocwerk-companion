import Foundation

/// One part of a highlight, on a chip of its own.
struct HighlightChip: Equatable, Sendable {
    /// Of no other chip in any highlight.
    let key: String
    let name: String
    /// What its holds are, after their number: "3 holds moved".
    let word: String
    let look: HighlightLook
    /// Its holds, each with the walk's line about it.
    let lines: [UUID: String]

    var count: Int {
        lines.count
    }
}
