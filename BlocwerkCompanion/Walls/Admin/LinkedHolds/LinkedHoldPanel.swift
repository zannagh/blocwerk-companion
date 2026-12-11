import Foundation

/// A live panel to choose as the winner for linked holds, numbered as the wall page names panels ("Panel 2/3").
struct LinkedHoldPanel: Codable, Hashable, Sendable {
    let col: Int
    let row: Int
    let number: Int

    var cell: LinkedHoldCell {
        LinkedHoldCell(col: col, row: row)
    }
}
