/// The sections whose last map read had no picture for them, so that their pages hold no room for one.
@MainActor
final class BareSections {
    static let shared = BareSections()

    private var keys: Set<String> = []

    func contains(_ key: String) -> Bool {
        keys.contains(key)
    }

    func note(_ key: String, isBare: Bool) {
        if isBare {
            keys.insert(key)
        } else {
            keys.remove(key)
        }
    }
}
