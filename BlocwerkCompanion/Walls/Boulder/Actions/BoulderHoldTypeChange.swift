import Foundation

/// A boulder's new hold types as a save sends them: the keys (built-in names, `custom-<bit>` for the wall's own), and
/// every flag the app can show and switch off on this wall (the server's `knownHoldTypes`), so a stored type outside it
/// is kept.
struct BoulderHoldTypeChange: Hashable, Sendable {
    let keys: [String]
    let known: Int
}
