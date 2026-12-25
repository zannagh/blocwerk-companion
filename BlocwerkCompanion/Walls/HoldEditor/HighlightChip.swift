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
    /// Its holds stay dark until the chip is pressed.
    var startsOff = false
    /// The number written on a hold where it fits.
    var numbers: [UUID: Int] = [:]

    var count: Int {
        lines.count
    }
}
