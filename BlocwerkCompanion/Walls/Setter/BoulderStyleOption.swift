import Foundation

/// One style tag: its flag, label, symbol and what it means.
struct BoulderStyleOption: Hashable, Sendable {
    let flag: Int
    let label: String
    let symbol: String
    let description: String
}
