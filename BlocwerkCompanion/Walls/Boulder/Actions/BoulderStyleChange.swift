import Foundation

/// A boulder's new styles as a save sends them: the flags set, and every flag the app can show and switch off on this
/// wall (the server's `knownStyles`), so a stored style outside it is kept.
struct BoulderStyleChange: Hashable, Sendable {
    let value: Int
    let known: Int
}
