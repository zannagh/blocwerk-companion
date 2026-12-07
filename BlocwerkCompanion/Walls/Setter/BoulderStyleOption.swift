import Foundation

/// One style tag: its flag, label, icon and what it means.
struct BoulderStyleOption: Hashable, Sendable {
    let flag: Int
    let label: String
    /// The web's icon for it, an asset of `BrowseIcons`.
    let icon: String
    let description: String
}
